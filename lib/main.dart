import 'package:flutter/material.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import 'services/api_service.dart';
import 'services/storage_service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

void main() async {
  await dotenv.load(fileName: ".env");
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NASA APOD Gallery',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const ApodGalleryPage(),
    );
  }
}

class ApodGalleryPage extends StatefulWidget {
  const ApodGalleryPage({super.key});

  @override
  State<ApodGalleryPage> createState() => _ApodGalleryPageState();
}

class _ApodGalleryPageState extends State<ApodGalleryPage> {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  List<Map<String, dynamic>> _savedImages = [];
  bool _isLoading = false;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadSavedImages();
    _fetchTodayImage();
  }

  Future<void> _loadSavedImages() async {
    setState(() => _isLoading = true);

    final images = await _storageService.getSavedImages();

    setState(() {
      _savedImages = images;
      _isLoading = false;
    });
  }

  Future<void> _fetchTodayImage() async {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    // Check if we already have today's image
    final hasToday = await _storageService.hasImageForDate(today);

    if (!hasToday) {
      final apod = await _apiService.fetchApod();

      if (apod != null) {
        final saved = await _storageService.saveApod(apod);

        if (saved) {
          _loadSavedImages();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Đã tải ảnh mới từ NASA APOD!')),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Không thể tải ảnh. Vui lòng kiểm tra kết nối mạng.',
                ),
                backgroundColor: Colors.orange,
              ),
            );
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Không thể kết nối đến NASA API.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _fetchMoreImages() async {
    setState(() => _isLoading = true);

    final endDate = DateTime.now();
    final startDate = endDate.subtract(const Duration(days: 10));

    final dateFormat = DateFormat('yyyy-MM-dd');
    final apods = await _apiService.fetchApodRange(
      dateFormat.format(startDate),
      dateFormat.format(endDate),
    );

    int successCount = 0;
    int failCount = 0;

    for (var apod in apods) {
      final hasImage = await _storageService.hasImageForDate(apod.date);
      if (!hasImage && apod.mediaType == 'image') {
        final saved = await _storageService.saveApod(apod);
        if (saved) {
          successCount++;
        } else {
          failCount++;
        }
      }
    }

    await _loadSavedImages();

    if (mounted) {
      final message = successCount > 0
          ? 'Đã tải $successCount ảnh${failCount > 0 ? " ($failCount thất bại)" : ""}!'
          : 'Không thể tải ảnh. Vui lòng kiểm tra kết nối mạng.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: failCount > 0 ? Colors.orange : null,
        ),
      );
    }
  }

  Future<void> _clearAllImages() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xác nhận'),
        content: const Text('Bạn có chắc muốn xóa tất cả ảnh đã lưu?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _storageService.clearAllImages();
      await _loadSavedImages();

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Đã xóa tất cả ảnh!')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('NASA APOD Gallery'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _isLoading ? null : _fetchMoreImages,
            tooltip: 'Tải thêm ảnh',
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _savedImages.isEmpty ? null : _clearAllImages,
            tooltip: 'Xóa tất cả',
          ),
        ],
      ),
      body: _isLoading && _savedImages.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _savedImages.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.photo_library, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text(
                    'Chưa có ảnh nào',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _fetchMoreImages,
                    icon: const Icon(Icons.download),
                    label: const Text('Tải ảnh từ NASA'),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: CarouselSlider.builder(
                    itemCount: _savedImages.length,
                    itemBuilder: (context, index, realIndex) {
                      final image = _savedImages[index];
                      final localPath = image['localPath'] as String;

                      return GestureDetector(
                        onTap: () => _showImageDetail(image),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 5.0),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10.0),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.file(
                                  File(localPath),
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      color: Colors.grey[300],
                                      child: const Icon(
                                        Icons.broken_image,
                                        size: 64,
                                        color: Colors.grey,
                                      ),
                                    );
                                  },
                                ),
                                Positioned(
                                  bottom: 0,
                                  left: 0,
                                  right: 0,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.bottomCenter,
                                        end: Alignment.topCenter,
                                        colors: [
                                          Colors.black.withOpacity(0.8),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                    padding: const EdgeInsets.all(16.0),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          image['title'] as String,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          image['date'] as String,
                                          style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                    options: CarouselOptions(
                      height: MediaQuery.of(context).size.height * 0.6,
                      enlargeCenterPage: true,
                      autoPlay: false,
                      enableInfiniteScroll: false,
                      initialPage: 0,
                      onPageChanged: (index, reason) {
                        setState(() => _currentIndex = index);
                      },
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: _savedImages.asMap().entries.map((entry) {
                      return Container(
                        width: 8.0,
                        height: 8.0,
                        margin: const EdgeInsets.symmetric(horizontal: 4.0),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _currentIndex == entry.key
                              ? Theme.of(context).colorScheme.primary
                              : Colors.grey.withOpacity(0.4),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
      floatingActionButton: _isLoading
          ? const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : null,
    );
  }

  void _showImageDetail(Map<String, dynamic> image) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Image.file(
                        File(image['localPath'] as String),
                        fit: BoxFit.cover,
                        width: double.infinity,
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              image['title'] as String,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              image['date'] as String,
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              image['explanation'] as String,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Đóng'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
