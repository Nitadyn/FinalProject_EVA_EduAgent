import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../../models/material_item.dart';
import '../../models/study_stats.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../utils/file_saver.dart';
import '../../utils/theme.dart';

import '../chat/chat_screen.dart';
import '../flashcard/flashcard_screen.dart';
import '../quiz/quiz_screen.dart';
import '../profile/profile_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final ApiService _apiService = ApiService();
  final ImagePicker _imagePicker = ImagePicker();

  List<MaterialItem> _materials = [];
  StudyStats? _stats;
  bool _isLoadingMaterials = true;
  bool _isUploading = false;
  String _uploadProgressMessage = '';
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    _loadMaterials();
    _loadStats();
  }

  Future<void> _loadMaterials() async {
    setState(() => _isLoadingMaterials = true);
    try {
      final materials = await _apiService.getMaterials();
      setState(() {
        _materials = materials;
        _isLoadingMaterials = false;
      });
    } catch (e) {
      setState(() => _isLoadingMaterials = false);
      _showSnackBar('Gagal memuat materi: $e', Colors.redAccent);
    }
  }

  Future<void> _loadStats() async {
    try {
      final stats = await _apiService.getStudyStats();
      setState(() {
        _stats = stats;
      });
    } catch (e) {
      debugPrint('Failed loading stats: $e');
    }
  }

  void _showSnackBar(String message, Color backgroundColor) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: backgroundColor),
    );
  }

  // File picker handler
  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'docx', 'pptx', 'doc', 'ppt', 'png', 'jpg', 'jpeg'],
      );

      if (result != null) {
        final name = result.files.single.name;
        if (kIsWeb) {
          final bytes = result.files.single.bytes;
          if (bytes != null) {
            await _uploadMaterial(fileBytes: bytes, originalName: name);
          } else {
            _showSnackBar('Gagal membaca data file PDF.', Colors.redAccent);
          }
        } else {
          final path = result.files.single.path;
          if (path != null) {
            await _uploadMaterial(filePath: path, originalName: name);
          }
        }
      }
    } catch (e) {
      _showSnackBar('Gagal memilih file: $e', Colors.redAccent);
    }
  }

  // Camera OCR handler
  Future<void> _captureImage() async {
    try {
      final XFile? photo = await _imagePicker.pickImage(source: ImageSource.camera);
      if (photo != null) {
        final name = 'Foto_OCR_${DateTime.now().millisecondsSinceEpoch}.jpg';
        if (kIsWeb) {
          final bytes = await photo.readAsBytes();
          await _uploadMaterial(fileBytes: bytes, originalName: name);
        } else {
          await _uploadMaterial(filePath: photo.path, originalName: name);
        }
      }
    } catch (e) {
      _showSnackBar('Gagal mengambil gambar: $e', Colors.redAccent);
    }
  }

  Future<void> _uploadMaterial({
    String? filePath,
    List<int>? fileBytes,
    required String originalName,
  }) async {
    setState(() {
      _isUploading = true;
      _uploadProgressMessage = 'Mengekstrak teks & melatih memori EVA...\nEVA juga menyiapkan kuis latihan untukmu! 📝';
    });

    try {
      await _apiService.uploadMaterial(
        filePath: filePath,
        fileBytes: fileBytes,
        originalName: originalName,
      );
      _showSnackBar('Materi berhasil diunggah dan diproses oleh EVA!', AppTheme.success);
      _loadData();
    } catch (e) {
      _showSnackBar(e.toString().replaceAll('Exception: ', ''), Colors.redAccent);
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _deleteMaterial(int id) async {
    try {
      await _apiService.deleteMaterial(id);
      _showSnackBar('Materi berhasil dihapus.', AppTheme.success);
      _loadMaterials();
    } catch (e) {
      _showSnackBar(e.toString().replaceAll('Exception: ', ''), Colors.redAccent);
    }
  }

  // Show bottom sheet options for a material
  void _showMaterialOptions(MaterialItem material) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Handle bar
                  Center(
                    child: Container(
                      width: 40, height: 4,
                      decoration: BoxDecoration(color: AppTheme.border, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    material.originalName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textDark),
                  ),
                  Text(
                    'Tipe: ${material.fileType.toUpperCase()} • ${material.chunkCount} Chunks',
                    style: const TextStyle(color: AppTheme.subtitle, fontSize: 13),
                  ),
                  const SizedBox(height: 20),
                  
                  // 1. AI Chat
                  _buildSheetOption(
                    imagePath: 'assets/images/eva_fitur_idea.png',
                    title: 'Tanya EVA (Asisten Belajar)',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(material: material))).then((_) => _loadStats());
                    },
                  ),
                  
                  // 2. Ringkasan
                  _buildSheetOption(
                    imagePath: 'assets/images/eva_fitur_materi.png',
                    title: 'Ringkasan Materi (Markdown)',
                    onTap: () {
                      Navigator.pop(context);
                      _showSummaryDialog(material);
                    },
                  ),
    
                  // 3. Flashcards
                  _buildSheetOption(
                    imagePath: 'assets/images/eva_fitur_streak.png',
                    title: 'Review Flashcards',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => FlashcardScreen(material: material))).then((_) => _loadStats());
                    },
                  ),
    
                  // 4. Kuis
                  _buildSheetOption(
                    imagePath: 'assets/images/eva_fitur_quiz.png',
                    title: 'Kerjakan Kuis Cerdas',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => QuizScreen(material: material))).then((_) => _loadStats());
                    },
                  ),
    
                  const Divider(color: AppTheme.border),
                  
                  // 5. Hapus
                  _buildSheetOption(
                    icon: Icons.delete_forever_rounded,
                    iconColor: Colors.redAccent,
                    iconBg: const Color(0xFFFEE2E2),
                    title: 'Hapus Materi',
                    titleColor: Colors.redAccent,
                    onTap: () {
                      Navigator.pop(context);
                      _showDeleteConfirm(material);
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSheetOption({
    IconData? icon,
    String? imagePath,
    Color? iconColor,
    Color? iconBg,
    required String title,
    Color? titleColor,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: imagePath != null
          ? Image.asset(imagePath, width: 40, height: 40, fit: BoxFit.contain)
          : Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconBg ?? Colors.grey.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor ?? Colors.grey, size: 22),
            ),
      title: Text(title, style: TextStyle(color: titleColor ?? AppTheme.textDark, fontWeight: FontWeight.w500)),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppTheme.subtitleLight),
      onTap: onTap,
    );
  }

  // Summary Dialog
  void _showSummaryDialog(MaterialItem material) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return _SummaryDialogWidget(material: material, apiService: _apiService);
      },
    ).then((_) => _loadStats());
  }

  void _showDeleteConfirm(MaterialItem material) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: const Text('Hapus Materi?', style: TextStyle(color: AppTheme.textDark)),
          content: Text('Apakah Anda yakin ingin menghapus "${material.originalName}"? Data kuis, flashcard, dan chat terkait materi ini juga akan terhapus permanen.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal', style: TextStyle(color: AppTheme.subtitle)),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _deleteMaterial(material.id);
              },
              child: const Text('Hapus', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      centerTitle: false,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset('assets/images/eva_fitur_profile.png', height: 32, width: 32, fit: BoxFit.cover),
          ),
          const SizedBox(width: 10),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [AppTheme.primary, AppTheme.primaryDark],
            ).createShader(bounds),
            child: const Text('EVA', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 2)),
          ),
        ],
      ),
      actions: [
        if (_currentIndex == 0)
          IconButton(
            icon: const Icon(Icons.account_circle_rounded, size: 30, color: AppTheme.textDark),
            onPressed: () {
              setState(() => _currentIndex = 3);
            },
          ),
      ],
    );
  }

  Widget _buildBody() {
    final authService = Provider.of<AuthService>(context);

    switch (_currentIndex) {
      case 0:
        return RefreshIndicator(
          color: AppTheme.primary,
          onRefresh: _loadData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Welcome
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Halo, ${authService.userName ?? 'Siswa'}! 👋',
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                            ),
                            const Text(
                              'EVA siap menemani perjalanan belajarmu hari ini!',
                              style: TextStyle(color: AppTheme.subtitle, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Image.asset(
                        'assets/images/eva_waving.png',
                        height: 70,
                        fit: BoxFit.contain,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // 2. Streak Card
                  _buildStreakCard(),
                  const SizedBox(height: 24),

                  // 3. Upload Buttons
                  _buildUploadSection(),
                  const SizedBox(height: 28),

                  // 4. Materials List
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Materi Belajar Anda',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textDark),
                      ),
                      IconButton(
                        icon: const Icon(Icons.sync_rounded, color: AppTheme.primary),
                        onPressed: _loadMaterials,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildMaterialsList(),
                ],
              ),
            ),
          ),
        );
      case 1:
        return _buildChatHub();
      case 2:
        return _buildQuizHub();
      case 3:
        return const ProfileScreen(showAppBar: false);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildChatHub() {
    if (_materials.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.forum_outlined, size: 64, color: AppTheme.subtitleLight),
              const SizedBox(height: 16),
              const Text('Belum Ada Materi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textDark)),
              const SizedBox(height: 8),
              const Text(
                'Unggah dokumen PDF, DOCX, PPTX, atau foto terlebih dahulu di tab Beranda untuk mulai mengobrol dengan EVA.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.subtitle),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'PILIH MATERI BELAJAR UNTUK TANYA EVA',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppTheme.subtitle, letterSpacing: 1.2),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: _materials.length,
              itemBuilder: (context, index) {
                final m = _materials[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: AppTheme.evaBadgeBg, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.forum_rounded, color: AppTheme.primary, size: 22),
                    ),
                    title: Text(m.originalName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textDark)),
                    subtitle: Text('${m.fileType.toUpperCase()} • ${m.chunkCount} Potongan', style: const TextStyle(color: AppTheme.subtitle, fontSize: 12)),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppTheme.subtitleLight),
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(material: m))).then((_) => _loadStats());
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuizHub() {
    if (_materials.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.quiz_outlined, size: 64, color: AppTheme.subtitleLight),
              const SizedBox(height: 16),
              const Text('Belum Ada Materi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textDark)),
              const SizedBox(height: 8),
              const Text(
                'Unggah dokumen PDF, DOCX, PPTX, atau foto terlebih dahulu di tab Beranda untuk mulai berlatih kuis.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.subtitle),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'PILIH MATERI BELAJAR UNTUK KUIS EVA',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppTheme.subtitle, letterSpacing: 1.2),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: _materials.length,
              itemBuilder: (context, index) {
                final m = _materials[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: const Color(0xFFF3E8FF), borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.quiz_rounded, color: AppTheme.accent2, size: 22),
                    ),
                    title: Text(m.originalName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textDark)),
                    subtitle: Text('${m.fileType.toUpperCase()} • ${m.chunkCount} Potongan', style: const TextStyle(color: AppTheme.subtitle, fontSize: 12)),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppTheme.subtitleLight),
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => QuizScreen(material: m))).then((_) => _loadStats());
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppBar(),
      body: _buildBody(),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppTheme.border, width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() => _currentIndex = index);
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: AppTheme.primary,
          unselectedItemColor: AppTheme.subtitleLight,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.primaryDark),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: 'Beranda'),
            BottomNavigationBarItem(icon: Icon(Icons.forum_rounded), label: 'Tanya EVA'),
            BottomNavigationBarItem(icon: Icon(Icons.quiz_rounded), label: 'Kuis'),
            BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profil'),
          ],
        ),
      ),
    );
  }

  Widget _buildStreakCard() {
    final currentStreak = _stats?.currentStreak ?? 0;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [AppTheme.streakBgStart, AppTheme.streakBgEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // Streak Mascot (waving star)
              Image.asset(
                'assets/images/eva_fitur_streak.png',
                height: 54,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 12),
              
              // Streak text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$currentStreak Hari Streak!',
                      style: const TextStyle(color: AppTheme.textDark, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      currentStreak > 0 ? 'Pertahankan semangat belajarmu!' : 'Belajar hari ini untuk memulai streak!',
                      style: TextStyle(color: AppTheme.textDark.withValues(alpha: 0.7), fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: Colors.white24),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMiniStat(Icons.quiz_rounded, '${_stats?.quizzesCompleted ?? 0} Kuis'),
              _buildMiniStat(Icons.style_rounded, '${_stats?.flashcardsReviewed ?? 0} Cards'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppTheme.textDark.withValues(alpha: 0.6)),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(color: AppTheme.textDark, fontSize: 12, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildUploadSection() {
    if (_isUploading) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          children: [
            const CircularProgressIndicator(color: AppTheme.primary),
            const SizedBox(height: 16),
            Text(_uploadProgressMessage, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textDark)),
          ],
        ),
      );
    }

    return Row(
      children: [
        // 1. Upload PDF Button
        Expanded(
          child: InkWell(
            onTap: _pickFile,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                children: [
                  Image.asset(
                    'assets/images/eva_fitur_pdf.png',
                    height: 60,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 10),
                  const Text('Unggah PDF', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textDark)),
                  const Text('Materi Buku / Catatan', style: TextStyle(fontSize: 10, color: AppTheme.subtitle)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),

        // 2. Camera OCR Button
        Expanded(
          child: InkWell(
            onTap: _captureImage,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                children: [
                  Image.asset(
                    'assets/images/eva_fitur_camera.png',
                    height: 60,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 10),
                  const Text('Foto & OCR', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textDark)),
                  const Text('Foto Kertas / Papan Tulis', style: TextStyle(fontSize: 10, color: AppTheme.subtitle)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMaterialsList() {
    if (_isLoadingMaterials) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(36.0),
          child: CircularProgressIndicator(color: AppTheme.primary),
        ),
      );
    }

    if (_materials.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: const Column(
          children: [
            Icon(Icons.folder_open_rounded, size: 48, color: AppTheme.subtitleLight),
            SizedBox(height: 12),
            Text('Belum ada materi terunggah.', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.subtitle)),
            Text(
              'Gunakan tombol di atas untuk mengunggah materi pertama Anda!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppTheme.subtitle),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _materials.length,
      itemBuilder: (context, index) {
        final material = _materials[index];
        final isPdf = material.fileType == 'pdf';
        
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border),
          ),
          child: ListTile(
            leading: Image.asset(
              isPdf ? 'assets/images/eva_fitur_pdf.png' : 'assets/images/eva_fitur_camera.png',
              width: 40,
              height: 40,
              fit: BoxFit.contain,
            ),
            title: Text(
              material.originalName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textDark),
            ),
            subtitle: Text(
              '${material.chunkCount} potongan teks • ${material.uploadedAt.split('T')[0]}',
              style: const TextStyle(fontSize: 11, color: AppTheme.subtitleLight),
            ),
            trailing: const Icon(Icons.more_vert_rounded, color: AppTheme.subtitle),
            onTap: () => _showMaterialOptions(material),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════
// Helper Stateful Widget for Summary Dialog
// ═══════════════════════════════════════════
class _SummaryDialogWidget extends StatefulWidget {
  final MaterialItem material;
  final ApiService apiService;

  const _SummaryDialogWidget({
    required this.material,
    required this.apiService,
  });

  @override
  State<_SummaryDialogWidget> createState() => _SummaryDialogWidgetState();
}

class _SummaryDialogWidgetState extends State<_SummaryDialogWidget> {
  String _summary = '';
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchSummary();
  }

  Future<void> _fetchSummary({bool force = false}) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final summary = await widget.apiService.getSummary(
        widget.material.id,
        forceGenerate: force,
      );
      
      // Log activity summary
      await widget.apiService.logActivity('summary', widget.material.id);

      setState(() {
        _summary = summary;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Expanded(child: Text('Ringkasan Materi', style: TextStyle(color: AppTheme.textDark))),
          if (!_isLoading && _error == null)
            IconButton(
              icon: const Icon(Icons.restart_alt_rounded, size: 20, color: AppTheme.primary),
              tooltip: 'Generate Ulang',
              onPressed: () => _fetchSummary(force: true),
            ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        height: 400,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
            : _error != null
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 40, color: Colors.redAccent),
                      const SizedBox(height: 12),
                      Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.subtitle)),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => _fetchSummary(),
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  )
                : SingleChildScrollView(
                    child: MarkdownBody(
                      data: _summary,
                      selectable: true,
                    ),
                  ),
      ),
      actions: [
        if (!_isLoading && _error == null && _summary.isNotEmpty) ...[
          TextButton.icon(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await Clipboard.setData(ClipboardData(text: _summary));
              messenger.showSnackBar(
                const SnackBar(
                  content: Text('Ringkasan disalin ke clipboard! 📋'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            icon: const Icon(Icons.copy_all_rounded, size: 18, color: AppTheme.primary),
            label: const Text('Salin', style: TextStyle(color: AppTheme.primary)),
          ),
          TextButton.icon(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                final safeName = widget.material.originalName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
                final dotIndex = safeName.lastIndexOf('.');
                final baseName = dotIndex != -1 ? safeName.substring(0, dotIndex) : safeName;
                final downloadName = 'Ringkasan_$baseName.txt';
                
                await saveSummaryFile(_summary, downloadName);
                
                messenger.showSnackBar(
                  SnackBar(
                    content: Text('File ringkasan diunduh: $downloadName 📥'),
                    duration: const Duration(seconds: 2),
                  ),
                );
              } catch (e) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text('Gagal mengunduh file: $e'),
                    backgroundColor: Colors.redAccent,
                  ),
                );
              }
            },
            icon: const Icon(Icons.download_rounded, size: 18, color: AppTheme.primary),
            label: const Text('Unduh', style: TextStyle(color: AppTheme.primary)),
          ),
        ],
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tutup', style: TextStyle(color: AppTheme.subtitle)),
        ),
      ],
    );
  }
}
