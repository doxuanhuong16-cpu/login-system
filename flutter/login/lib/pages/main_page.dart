import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../core/app_colors.dart';
import '../services/auth_api.dart';
import '../services/token_store.dart';

enum _SortMode { none, priceLowToHigh, priceHighToLow }

class SalePage extends StatefulWidget {
  const SalePage({super.key});

  @override
  State<SalePage> createState() => _SalePageState();
}

class _SalePageState extends State<SalePage> {
  static const _headerImages = [
    'assets/images/street_clothes_header.png',
    'assets/images/home_hero_fashion.png',
    'assets/images/visual_search_outfit.png',
  ];

  late final PageController _headerController;
  late Future<_CatalogProducts> _catalogProducts;
  Timer? _slideTimer;
  int _headerIndex = 0;

  @override
  void initState() {
    super.initState();
    _headerController = PageController();
    _catalogProducts = _loadCatalogProducts();
    _slideTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_headerController.hasClients) return;
      _headerIndex = (_headerIndex + 1) % _headerImages.length;
      _headerController.animateToPage(
        _headerIndex,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _slideTimer?.cancel();
    _headerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Stack(
              children: [
                RefreshIndicator(
                  onRefresh: _refreshCatalogProducts,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverAppBar(
                        pinned: true,
                        expandedHeight: 176,
                        collapsedHeight: 82,
                        toolbarHeight: 82,
                        backgroundColor: Colors.black,
                        automaticallyImplyLeading: false,
                        flexibleSpace: _StreetHeader(
                          controller: _headerController,
                          images: _headerImages,
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: FutureBuilder<_CatalogProducts>(
                          future: _catalogProducts,
                          builder: (context, snapshot) {
                            final products = snapshot.data;
                            return Column(
                              children: [
                                _ProductSection(
                                  title: 'Sale',
                                  subtitle: 'Super summer sale',
                                  products: products?.sale ?? const [],
                                ),
                                _ProductSection(
                                  title: 'New',
                                  subtitle: 'You\'ve never seen it before!',
                                  products: products?.newProducts ?? const [],
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 96)),
                    ],
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _BottomNavigation(activeIndex: 0),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _refreshCatalogProducts() async {
    final nextLoad = _loadCatalogProducts();
    setState(() {
      _catalogProducts = nextLoad;
    });
    await nextLoad;
  }

  Future<_CatalogProducts> _loadCatalogProducts() async {
    final responses = await Future.wait([
      _loadProductsByType('sale'),
      _loadProductsByType('new'),
    ]);

    return _CatalogProducts(sale: responses[0], newProducts: responses[1]);
  }

  Future<List<ProductData>> _loadProductsByType(String type) async {
    try {
      final uri = Uri.parse('${AuthApi.baseUrl}/api/products?tag=$type');
      final response = await http
          .get(uri, headers: const {'ngrok-skip-browser-warning': 'true'})
          .timeout(const Duration(seconds: 12));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const [];
      }

      final decoded = jsonDecode(response.body) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map((json) => ProductData.fromJson(json, type))
          .toList();
    } catch (_) {
      return const [];
    }
  }
}

class _CatalogProducts {
  const _CatalogProducts({required this.sale, required this.newProducts});

  final List<ProductData> sale;
  final List<ProductData> newProducts;
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _currentIndex = 0;
  late final PageController _bannerController;
  late Future<_CatalogProducts> _catalogProducts;

  @override
  void initState() {
    super.initState();
    _bannerController = PageController(initialPage: _currentIndex);
    _catalogProducts = _loadCatalogProducts();
  }

  @override
  void dispose() {
    _bannerController.dispose();
    super.dispose();
  }

  void _onBannerChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Stack(
              children: [
                RefreshIndicator(
                  onRefresh: _refreshCatalogProducts,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: _BannerHero(
                          controller: _bannerController,
                          currentIndex: _currentIndex,
                          onPageChanged: _onBannerChanged,
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: FutureBuilder<_CatalogProducts>(
                          future: _catalogProducts,
                          builder: (context, snapshot) {
                            final products = snapshot.data;
                            return AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              transitionBuilder:
                                  (Widget child, Animation<double> animation) {
                                    return FadeTransition(
                                      opacity: animation,
                                      child: child,
                                    );
                                  },
                              child: _buildCategoryContent(products),
                            );
                          },
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 96)),
                    ],
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _BottomNavigation(activeIndex: 0),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _refreshCatalogProducts() async {
    final nextLoad = _loadCatalogProducts();
    setState(() {
      _catalogProducts = nextLoad;
    });
    await nextLoad;
  }

  Future<_CatalogProducts> _loadCatalogProducts() async {
    final responses = await Future.wait([
      _loadProductsByType('sale'),
      _loadProductsByType('new'),
    ]);

    return _CatalogProducts(sale: responses[0], newProducts: responses[1]);
  }

  Future<List<ProductData>> _loadProductsByType(String type) async {
    try {
      final uri = Uri.parse('${AuthApi.baseUrl}/api/products?tag=$type');
      final response = await http
          .get(uri, headers: const {'ngrok-skip-browser-warning': 'true'})
          .timeout(const Duration(seconds: 12));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const [];
      }

      final decoded = jsonDecode(response.body) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map((json) => ProductData.fromJson(json, type))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Widget _buildCategoryContent(_CatalogProducts? products) {
    switch (_currentIndex) {
      case 0:
        return _FashionSaleContent(
          key: const ValueKey('fashion-sale'),
          products: products,
        );
      case 1:
        return _StreetClothesContent(
          key: const ValueKey('street-clothes'),
          products: products,
        );
      case 2:
        return const SizedBox.shrink(key: ValueKey('new-collection'));
      default:
        return const SizedBox.shrink();
    }
  }
}

class _BannerHero extends StatelessWidget {
  const _BannerHero({
    required this.controller,
    required this.currentIndex,
    required this.onPageChanged,
  });

  final PageController controller;
  final int currentIndex;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final height = switch (currentIndex) {
      0 => 545.0,
      1 => 168.0,
      _ => 730.0,
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
      height: height,
      child: PageView(
        controller: controller,
        onPageChanged: onPageChanged,
        children: const [
          _FashionHeroSlide(),
          _StreetHeroSlide(),
          _NewCollectionSlide(),
        ],
      ),
    );
  }
}

class _StatusBarOverlay extends StatelessWidget {
  const _StatusBarOverlay();

  @override
  Widget build(BuildContext context) {
    return const Positioned(top: 10, left: 20, right: 14, child: _StatusBar());
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar();

  @override
  Widget build(BuildContext context) {
    const color = Colors.black;

    return Row(
      children: [
        Text(
          '9:41',
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
        const Spacer(),
        Icon(Icons.signal_cellular_alt, size: 16, color: color),
        const SizedBox(width: 3),
        Icon(Icons.wifi, size: 16, color: color),
        const SizedBox(width: 3),
        Icon(Icons.battery_full, size: 18, color: color),
      ],
    );
  }
}

class _FashionHeroSlide extends StatelessWidget {
  const _FashionHeroSlide();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/home_hero_fashion.png',
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x00000000), Color(0x20000000), Color(0xB0000000)],
              stops: [0.48, 0.72, 1],
            ),
          ),
        ),
        const _StatusBarOverlay(),
        Positioned(
          left: 14,
          bottom: 106,
          child: Text(
            'Fashion\nsale',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 42,
              height: 0.94,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
            ),
          ),
        ),
        Positioned(
          left: 14,
          bottom: 58,
          child: SizedBox(
            width: 160,
            height: 36,
            child: ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.red,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: const Text(
                'Check',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StreetHeroSlide extends StatelessWidget {
  const _StreetHeroSlide();

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/street_clothes_header.png',
          fit: BoxFit.cover,
          alignment: Alignment.center,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x00000000), Color(0x90000000)],
            ),
          ),
        ),
        const _StatusBarOverlay(),
        const Positioned(
          left: 18,
          right: 18,
          bottom: 17,
          child: Text(
            'Street clothes',
            style: TextStyle(
              color: Colors.white,
              fontSize: 31,
              height: 1,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
            ),
          ),
        ),
      ],
    );
  }
}

class _NewCollectionSlide extends StatelessWidget {
  const _NewCollectionSlide();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          flex: 1,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                'assets/images/new_collection_red_wall.png',
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0x82000000)],
                    stops: [0.55, 1],
                  ),
                ),
              ),
              const _StatusBarOverlay(),
              const Positioned(
                right: 18,
                bottom: 24,
                child: Text(
                  'New collection',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 29,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 1,
          child: Row(
            children: [
              Expanded(
                flex: 124,
                child: Column(
                  children: const [
                    Expanded(
                      child: _CollectionTextTile(
                        title: 'Summer\nsale',
                        color: AppColors.red,
                      ),
                    ),
                    Expanded(
                      child: _CollectionImageTile(
                        title: 'Black',
                        image: 'assets/images/black_collection_dark.png',
                        alignment: Alignment.center,
                      ),
                    ),
                  ],
                ),
              ),
              const Expanded(
                flex: 131,
                child: _CollectionImageTile(
                  title: 'Men\'s\nhoodies',
                  image: 'assets/images/mens_hoodies_building.png',
                  alignment: Alignment.center,
                  titleAlignment: Alignment.centerRight,
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CollectionTextTile extends StatelessWidget {
  const _CollectionTextTile({required this.title, required this.color});

  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const SalePage()));
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              title,
              style: TextStyle(
                color: color,
                fontSize: 30,
                height: 0.95,
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CollectionImageTile extends StatelessWidget {
  const _CollectionImageTile({
    required this.title,
    required this.image,
    required this.alignment,
    this.titleAlignment = Alignment.bottomLeft,
    this.textAlign = TextAlign.left,
  });

  final String title;
  final String image;
  final Alignment alignment;
  final Alignment titleAlignment;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black,
      child: InkWell(
        onTap: () {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('$title selected.')));
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(image, fit: BoxFit.cover, alignment: alignment),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x10000000), Color(0xB8000000)],
                ),
              ),
            ),
            Align(
              alignment: titleAlignment,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  title,
                  textAlign: textAlign,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    height: 0.96,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FashionSaleContent extends StatelessWidget {
  const _FashionSaleContent({required this.products, super.key});

  final _CatalogProducts? products;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ProductSection(
          title: 'New',
          subtitle: 'You\'ve never seen it before!',
          products: products?.newProducts ?? const [],
        ),
      ],
    );
  }
}

class _StreetClothesContent extends StatelessWidget {
  const _StreetClothesContent({required this.products, super.key});

  final _CatalogProducts? products;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ProductSection(
          title: 'Sale',
          subtitle: 'Super summer sale',
          products: products?.sale ?? const [],
        ),
        _ProductSection(
          title: 'New',
          subtitle: 'You\'ve never seen it before!',
          products: products?.newProducts ?? const [],
        ),
      ],
    );
  }
}

class _StreetHeader extends StatelessWidget {
  const _StreetHeader({required this.controller, required this.images});

  final PageController controller;
  final List<String> images;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final t = ((constraints.maxHeight - 82) / (176 - 82)).clamp(0.0, 1.0);
        final titleSize = 24 + (8 * t);
        final left = 14 + (2 * t);
        final bottom = 14 + (8 * t);

        return Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: controller,
              itemCount: images.length,
              itemBuilder: (context, index) {
                return Image.asset(
                  images[index],
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                );
              },
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.06),
                    Colors.black.withValues(alpha: 0.22),
                    Colors.black.withValues(alpha: 0.56),
                  ],
                ),
              ),
            ),
            const Positioned(
              top: 10,
              left: 34,
              child: Text(
                '9:41',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Positioned(
              top: 11,
              right: 14,
              child: Row(
                children: [
                  Icon(
                    Icons.signal_cellular_alt,
                    size: 16,
                    color: Colors.black,
                  ),
                  SizedBox(width: 3),
                  Icon(Icons.wifi, size: 16, color: Colors.black),
                  SizedBox(width: 3),
                  Icon(Icons.battery_full, size: 18, color: Colors.black),
                ],
              ),
            ),
            Positioned(
              left: left,
              bottom: bottom,
              child: Text(
                'Street clothes',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: titleSize,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ProductSection extends StatelessWidget {
  const _ProductSection({
    required this.title,
    required this.subtitle,
    required this.products,
  });

  final String title;
  final String subtitle;
  final List<ProductData> products;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 18, 0, 0),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 30,
                          height: 1,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: Color(0xFF9B9B9B),
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () {},
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.text,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(44, 26),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('View all', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 242,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: products.length,
              separatorBuilder: (_, index) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                return _ProductCard(data: products[index]);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class ProductData {
  const ProductData({
    required this.image,
    required this.badge,
    required this.brand,
    required this.name,
    required this.oldPrice,
    required this.price,
    this.darkBadge = false,
    this.id,
    this.rating = 5,
    this.reviewCount = 10,
  });

  factory ProductData.fromJson(Map<String, dynamic> json, String type) {
    final salePrice = _priceAsNumber(json['salePrice']) ?? 0;
    final comparePrice = _priceAsNumber(json['comparePrice']);
    final isSale = type.toLowerCase() == 'sale';
    final categories = json['categories'];
    String? brand;
    if (categories is List && categories.isNotEmpty) {
      final firstCategory = categories.first;
      if (firstCategory is Map<String, dynamic>) {
        brand = firstCategory['categoryName'] as String?;
      }
    }
    final productName = json['productName'] as String? ?? 'Product';
    final rating = _priceAsNumber(json['rating'])?.round() ?? 5;
    final reviewCount =
        _priceAsNumber(json['reviewCount'] ?? json['reviews'])?.round() ?? 10;

    return ProductData(
      id: (json['id'] ?? json['productId'] ?? json['_id'])?.toString(),
      image: json['image'] as String? ?? '',
      badge: isSale ? _saleBadge(salePrice, comparePrice) : 'NEW',
      brand: _brandForProduct(productName) ?? brand ?? 'Fashion',
      name: productName,
      oldPrice: isSale && comparePrice != null
          ? _formatPrice(comparePrice)
          : '',
      price: _formatPrice(salePrice),
      darkBadge: !isSale,
      rating: rating.clamp(0, 5).toInt(),
      reviewCount: reviewCount,
    );
  }

  final String? id;
  final String image;
  final String badge;
  final String brand;
  final String name;
  final String oldPrice;
  final String price;
  final bool darkBadge;
  final int rating;
  final int reviewCount;

  static num? _priceAsNumber(Object? value) {
    if (value is num) {
      return value;
    }
    return num.tryParse(value?.toString() ?? '');
  }

  static String _formatPrice(num value) {
    return '${value.toStringAsFixed(value % 1 == 0 ? 0 : 2)}\$';
  }

  static String _saleBadge(num salePrice, num? comparePrice) {
    if (comparePrice == null ||
        comparePrice <= 0 ||
        salePrice >= comparePrice) {
      return 'SALE';
    }

    final percent = ((comparePrice - salePrice) / comparePrice * 100).round();
    return '-$percent%';
  }

  static String? _brandForProduct(String name) {
    return switch (name.toLowerCase()) {
      'evening dress' => 'Dorothy Perkins',
      'sport dress' => 'Sitlly',
      'diamond dress' => 'Dorothy Perkins',
      'white shirt' => 'Mango Man',
      'denim jacket' => 'Mango',
      'pink dress' => 'Mango',
      _ => null,
    };
  }
}

void _openProductDetail(BuildContext context, ProductListItem item) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => ProductDetailPage(item: item)));
}

void _showFavoriteSizeSheet(BuildContext context, ProductListItem item) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.34),
    builder: (_) => _SizeSelectSheet(
      selectedSize: 'Size',
      buttonLabel: 'ADD TO FAVORITES',
      onSubmit: (size) async {
        if (context.mounted) Navigator.of(context).pop();
        try {
          await FavoritesRepository.add(
            FavoriteItem(product: item, size: size),
          );
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đã thêm vào mục yêu thích')),
          );
        } catch (_) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Cannot add favorite right now.')),
          );
        }
      },
    ),
  );
}

class ProductDetailPage extends StatefulWidget {
  const ProductDetailPage({super.key, required this.item});

  final ProductListItem item;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  String _size = 'Size';
  String _color = 'Black';
  late Future<List<ProductListItem>> _recommendedLoad;

  @override
  void initState() {
    super.initState();
    _recommendedLoad = _loadRecommendedProducts();
  }

  Future<List<ProductListItem>> _loadRecommendedProducts() async {
    try {
      final uri = Uri.parse('${AuthApi.baseUrl}/api/products').replace(
        queryParameters: {
          'recommended': 'true',
          'limit': '12',
          if (widget.item.id != null) 'productId': widget.item.id!,
          'exclude': widget.item.name,
        },
      );
      final response = await http
          .get(uri, headers: const {'ngrok-skip-browser-warning': 'true'})
          .timeout(const Duration(seconds: 12));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const [];
      }

      final decoded = jsonDecode(response.body);
      final rawProducts = decoded is List
          ? decoded
          : decoded is Map<String, dynamic>
          ? decoded['products'] ?? decoded['data'] ?? decoded['content']
          : null;
      if (rawProducts is! List) return const [];

      final products = rawProducts
          .whereType<Map<String, dynamic>>()
          .map(ProductListItem.fromJson)
          .where((product) => product.name != widget.item.name)
          .take(12)
          .toList();
      return products;
    } catch (_) {
      return const [];
    }
  }

  void _openReviews() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProductReviewsPage(item: widget.item)),
    );
  }

  void _showSizeSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.34),
      builder: (_) => _SizeSelectSheet(
        selectedSize: _size,
        onSelect: (size) {
          setState(() => _size = size);
        },
        onSubmit: (size) async {
          if (context.mounted) Navigator.of(context).pop();
          await _addProductToBag(
            context,
            BagItem(product: widget.item, size: size, color: _color),
          );
        },
      ),
    );
  }

  void _showAddToCartSizeSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.34),
      builder: (_) => _SizeSelectSheet(
        selectedSize: _size,
        buttonLabel: 'ADD TO CART',
        onSelect: (size) {
          setState(() => _size = size);
        },
        onSubmit: (size) async {
          if (context.mounted) Navigator.of(context).pop();
          await _addProductToBag(
            context,
            BagItem(product: widget.item, size: size, color: _color),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final imageHeight = (constraints.maxHeight * 0.54)
                    .clamp(350.0, 430.0)
                    .toDouble();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ProductDetailHeader(title: item.name),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              height: imageHeight,
                              width: double.infinity,
                              child: PageView(
                                children: [
                                  _ProductImage(
                                    image: item.image,
                                    fit: BoxFit.cover,
                                    alignment: Alignment.topCenter,
                                  ),
                                  _ProductImage(
                                    image: item.image,
                                    fit: BoxFit.cover,
                                    alignment: Alignment.centerRight,
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              color: Colors.white,
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                14,
                                16,
                                22,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _ProductSelectButton(
                                          value: _size,
                                          onTap: _showSizeSheet,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: _ProductOptionButton(
                                          value: _color,
                                          onChanged: (value) {
                                            if (value == null) return;
                                            setState(() => _color = value);
                                          },
                                          items: const [
                                            'Black',
                                            'White',
                                            'Red',
                                            'Blue',
                                            'Beige',
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      ValueListenableBuilder<int>(
                                        valueListenable:
                                            FavoritesRepository.changes,
                                        builder: (context, value, child) {
                                          final favorite =
                                              FavoritesRepository.isFavorite(
                                                item,
                                              );
                                          return _DetailFavoriteButton(
                                            favorite: favorite,
                                            onTap: () {
                                              _showFavoriteSizeSheet(
                                                context,
                                                item,
                                              );
                                            },
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: AppColors.text,
                                                fontSize: 20,
                                                height: 1,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 0,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              item.brand,
                                              style: const TextStyle(
                                                color: Color(0xFF9B9B9B),
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                                letterSpacing: 0,
                                              ),
                                            ),
                                            const SizedBox(height: 5),
                                            InkWell(
                                              onTap: _openReviews,
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 4,
                                                    ),
                                                child: _RatingStars(
                                                  rating: item.rating,
                                                  reviewCount: item.reviewCount,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        item.price,
                                        style: const TextStyle(
                                          color: AppColors.text,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    '${item.name} is a soft cotton jersey with decorative buttons down the front and a wide, fit-trimmed shape.',
                                    style: const TextStyle(
                                      color: AppColors.text,
                                      fontSize: 12,
                                      height: 1.35,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: 0,
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                  SizedBox(
                                    height: 48,
                                    child: ElevatedButton(
                                      onPressed: () async {
                                        if (_size == 'Size') {
                                          _showAddToCartSizeSheet();
                                          return;
                                        }
                                        final size = _size == 'Size'
                                            ? 'S'
                                            : _size;
                                        await _addProductToBag(
                                          context,
                                          BagItem(
                                            product: item,
                                            size: size,
                                            color: _color,
                                          ),
                                        );
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.red,
                                        foregroundColor: Colors.white,
                                        elevation: 4,
                                        shadowColor: AppColors.red.withValues(
                                          alpha: 0.3,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            24,
                                          ),
                                        ),
                                      ),
                                      child: const Text(
                                        'ADD TO CART',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                  const _ProductInfoRow(label: 'Shipping info'),
                                  const _ProductInfoRow(label: 'Support'),
                                  const SizedBox(height: 18),
                                  _RecommendedProductsSection(
                                    productsLoad: _recommendedLoad,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class ProductReviewsPage extends StatefulWidget {
  const ProductReviewsPage({super.key, required this.item});

  final ProductListItem item;

  @override
  State<ProductReviewsPage> createState() => _ProductReviewsPageState();
}

class _ProductReviewsPageState extends State<ProductReviewsPage> {
  late Future<ProductReviewsSummary> _reviewsLoad;
  final List<ProductReview> _postedReviews = [];
  bool _withPhotoOnly = false;
  bool _reviewSubmitted = false;

  @override
  void initState() {
    super.initState();
    _reviewsLoad = ReviewsRepository.load(widget.item);
  }

  Future<void> _refresh() async {
    final next = ReviewsRepository.load(
      widget.item,
      withPhotoOnly: _withPhotoOnly,
    );
    setState(() => _reviewsLoad = next);
    final summary = await next;
    if (!mounted) return;
    setState(() {
      _postedReviews.removeWhere(
        (posted) =>
            summary.reviews.any((review) => _sameReview(review, posted)),
      );
    });
  }

  Future<void> _writeReview() async {
    final posted = await showModalBottomSheet<ProductReview>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _WriteReviewSheet(product: widget.item),
    );
    if (posted != null && mounted) {
      setState(() {
        _postedReviews.removeWhere((review) => _sameReview(review, posted));
        _postedReviews.insert(0, posted);
        _reviewSubmitted = true;
      });
      unawaited(_refresh());
    }
  }

  ProductReviewsSummary _withPostedReviews(ProductReviewsSummary summary) {
    if (_postedReviews.isEmpty) {
      return summary.copyWith(
        currentUserReviewed: summary.currentUserReviewed || _reviewSubmitted,
      );
    }
    final reviews = [
      ..._postedReviews,
      ...summary.reviews.where(
        (review) =>
            !_postedReviews.any((posted) => _sameReview(review, posted)),
      ),
    ];
    return ProductReviewsSummary.fromReviews(
      widget.item,
      reviews,
      null,
      currentUserReviewed: true,
    );
  }

  bool _sameReview(ProductReview left, ProductReview right) {
    if (left.id?.isNotEmpty == true && right.id?.isNotEmpty == true) {
      return left.id == right.id;
    }
    return left.author == right.author &&
        left.rating == right.rating &&
        left.comment == right.comment;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 48,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.chevron_left, size: 26),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
                      child: Text(
                        'Rating&Reviews',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 26,
                          height: 1,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    Expanded(
                      child: FutureBuilder<ProductReviewsSummary>(
                        future: _reviewsLoad,
                        builder: (context, snapshot) {
                          final summary = _withPostedReviews(
                            snapshot.data ??
                                ProductReviewsSummary.fromProduct(widget.item),
                          );
                          final filteredReviews = _withPhotoOnly
                              ? summary.reviews
                                    .where((review) => review.hasPhoto)
                                    .toList()
                              : summary.reviews;

                          return RefreshIndicator(
                            onRefresh: _refresh,
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                              children: [
                                _ReviewsScoreHeader(summary: summary),
                                const SizedBox(height: 26),
                                Row(
                                  children: [
                                    Text(
                                      '${filteredReviews.length} reviews',
                                      style: const TextStyle(
                                        color: AppColors.text,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0,
                                      ),
                                    ),
                                    const Spacer(),
                                    SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: Checkbox(
                                        value: _withPhotoOnly,
                                        onChanged: (value) {
                                          final nextValue = value ?? false;
                                          final nextLoad =
                                              ReviewsRepository.load(
                                                widget.item,
                                                withPhotoOnly: nextValue,
                                              );
                                          setState(() {
                                            _withPhotoOnly = nextValue;
                                            _reviewsLoad = nextLoad;
                                          });
                                          unawaited(
                                            nextLoad.then((summary) {
                                              if (!mounted) return;
                                              setState(() {
                                                _postedReviews.removeWhere(
                                                  (posted) =>
                                                      summary.reviews.any(
                                                        (review) => _sameReview(
                                                          review,
                                                          posted,
                                                        ),
                                                      ),
                                                );
                                              });
                                            }),
                                          );
                                        },
                                        activeColor: AppColors.text,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            3,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'With photo',
                                      style: TextStyle(
                                        color: AppColors.text,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        letterSpacing: 0,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 64),
                                    child: Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  )
                                else if (snapshot.hasError)
                                  _ReviewMessage(
                                    text:
                                        'Cannot load reviews. Pull down to try again.',
                                    onRetry: _refresh,
                                  )
                                else if (filteredReviews.isEmpty)
                                  const _ReviewMessage(text: 'No reviews yet.')
                                else
                                  for (final review in filteredReviews) ...[
                                    _ReviewCard(review: review),
                                    const SizedBox(height: 28),
                                  ],
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                Positioned(
                  right: 16,
                  bottom: 34,
                  child: FutureBuilder<ProductReviewsSummary>(
                    future: _reviewsLoad,
                    builder: (context, snapshot) {
                      final summary = _withPostedReviews(
                        snapshot.data ??
                            ProductReviewsSummary.fromProduct(widget.item),
                      );
                      if (summary.currentUserReviewed) {
                        return const SizedBox.shrink();
                      }
                      return _WriteReviewButton(onPressed: _writeReview);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewsScoreHeader extends StatelessWidget {
  const _ReviewsScoreHeader({required this.summary});

  final ProductReviewsSummary summary;

  @override
  Widget build(BuildContext context) {
    final total = summary.totalReviews == 0 ? 1 : summary.totalReviews;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 76,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                summary.averageRating.toStringAsFixed(1),
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 34,
                  height: 0.92,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${summary.totalRatings} ratings',
                style: const TextStyle(
                  color: Color(0xFFB8B8B8),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            children: [
              for (var stars = 5; stars >= 1; stars--)
                _RatingDistributionRow(
                  stars: stars,
                  count: summary.distribution[stars] ?? 0,
                  total: total,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RatingDistributionRow extends StatelessWidget {
  const _RatingDistributionRow({
    required this.stars,
    required this.count,
    required this.total,
  });

  final int stars;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : count / total;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 62,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                for (var index = 0; index < stars; index++)
                  const Icon(Icons.star, color: Color(0xFFFFBA49), size: 12),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: ratio.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: Colors.transparent,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.red),
              ),
            ),
          ),
          SizedBox(
            width: 28,
            child: Text(
              '$count',
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Color(0xFF6E6E6E),
                fontSize: 11,
                fontWeight: FontWeight.w500,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});

  final ProductReview review;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(left: 10),
          padding: const EdgeInsets.fromLTRB(22, 18, 14, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      review.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                  Text(
                    review.displayDate,
                    style: const TextStyle(
                      color: Color(0xFFB8B8B8),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (var index = 0; index < 5; index++)
                    Icon(
                      Icons.star,
                      color: index < review.rating
                          ? const Color(0xFFFFBA49)
                          : const Color(0xFFD9D9D9),
                      size: 13,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                review.comment,
                style: const TextStyle(
                  color: Color(0xFF616161),
                  fontSize: 12,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0,
                ),
              ),
              if (review.hasPhoto) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 62,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount:
                        review.photoBytes.length + review.photoUrls.length,
                    separatorBuilder: (_, index) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      if (index < review.photoBytes.length) {
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.memory(
                            review.photoBytes[index],
                            width: 62,
                            height: 62,
                            fit: BoxFit.cover,
                          ),
                        );
                      }
                      final url =
                          review.photoUrls[index - review.photoBytes.length];
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          width: 62,
                          height: 62,
                          child: _ProductImage(
                            image: url,
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: const [
                  Text(
                    'Helpful',
                    style: TextStyle(
                      color: Color(0xFFB8B8B8),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.thumb_up, size: 14, color: Color(0xFFB8B8B8)),
                ],
              ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          top: -12,
          child: CircleAvatar(
            radius: 13,
            backgroundColor: AppColors.red.withValues(alpha: 0.12),
            backgroundImage: review.avatarUrl.isEmpty
                ? null
                : NetworkImage(review.avatarUrl),
            child: review.avatarUrl.isEmpty
                ? const Icon(Icons.person, color: AppColors.red, size: 16)
                : null,
          ),
        ),
      ],
    );
  }
}

class _ReviewMessage extends StatelessWidget {
  const _ReviewMessage({required this.text, this.onRetry});

  final String text;
  final Future<void> Function()? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 64),
      child: Center(
        child: Column(
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF9B9B9B),
                fontSize: 13,
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              TextButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ],
        ),
      ),
    );
  }
}

class _WriteReviewButton extends StatelessWidget {
  const _WriteReviewButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.edit, size: 16),
        label: const Text(
          'Write a review',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 0,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.red,
          foregroundColor: Colors.white,
          elevation: 6,
          shadowColor: AppColors.red.withValues(alpha: 0.34),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
        ),
      ),
    );
  }
}

class _WriteReviewSheet extends StatefulWidget {
  const _WriteReviewSheet({required this.product});

  final ProductListItem product;

  @override
  State<_WriteReviewSheet> createState() => _WriteReviewSheetState();
}

class _WriteReviewSheetState extends State<_WriteReviewSheet> {
  final _comment = TextEditingController();
  final _picker = ImagePicker();
  final List<Uint8List> _photoBytes = [];
  int _rating = 5;
  bool _loading = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    if (_loading) return;
    if (_photoBytes.length >= 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You can add up to 4 photos.')),
      );
      return;
    }

    final source = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 3,
                decoration: BoxDecoration(
                  color: const Color(0xFFBDBDBD),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Take photo'),
                onTap: () => Navigator.of(sheetContext).pop('camera'),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from gallery'),
                onTap: () => Navigator.of(sheetContext).pop('gallery'),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted || source == null) return;
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    if (source == 'camera') {
      await _pickCameraPhoto();
    } else if (source == 'gallery') {
      await _pickGalleryPhotos();
    }
  }

  Future<void> _pickGalleryPhotos() async {
    if (kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      // On iOS Web / PWA Standalone Mode, pickMultiImage is highly unstable.
      // Fallback to single image picker to ensure native iOS sheet opens reliably.
      await _pickSingleGalleryPhoto();
      return;
    }
    try {
      final images = await _picker.pickMultiImage(
        imageQuality: 82,
        maxWidth: 1280,
      );
      await _addPickedImages(images);
    } on PlatformException catch (error) {
      if (kIsWeb) {
        await _pickSingleGalleryPhoto();
        return;
      }
      if (!mounted) return;
      _showPickerError(error.message ?? 'Cannot pick photos right now.');
    } catch (_) {
      if (kIsWeb) {
        await _pickSingleGalleryPhoto();
        return;
      }
      if (!mounted) return;
      _showPickerError('Cannot pick photos right now.');
    }
  }

  Future<void> _pickCameraPhoto() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 82,
        maxWidth: 1280,
      );
      await _addPickedImages(image == null ? const [] : [image]);
    } on PlatformException catch (error) {
      if (kIsWeb) {
        await _pickSingleGalleryPhoto();
        return;
      }
      if (!mounted) return;
      _showPickerError(error.message ?? 'Cannot open camera right now.');
    } catch (_) {
      if (kIsWeb) {
        await _pickSingleGalleryPhoto();
        return;
      }
      if (!mounted) return;
      _showPickerError('Cannot open camera right now.');
    }
  }

  Future<void> _pickSingleGalleryPhoto() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 82,
        maxWidth: 1280,
      );
      await _addPickedImages(image == null ? const [] : [image]);
    } on PlatformException catch (error) {
      if (!mounted) return;
      _showPickerError(error.message ?? 'Cannot pick photos right now.');
    } catch (_) {
      if (!mounted) return;
      _showPickerError('Cannot pick photos right now.');
    }
  }

  Future<void> _addPickedImages(List<XFile> images) async {
    if (images.isEmpty || !mounted) return;
    final remainingSlots = 4 - _photoBytes.length;
    if (remainingSlots <= 0) return;

    final pickedBytes = <Uint8List>[];
    for (final image in images.take(remainingSlots)) {
      pickedBytes.add(await image.readAsBytes());
    }
    if (!mounted || pickedBytes.isEmpty) return;

    setState(() => _photoBytes.addAll(pickedBytes));
    if (images.length > remainingSlots) {
      _showPickerError('You can add up to 4 photos.');
    }
  }

  void _showPickerError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    final comment = _comment.text.trim();
    if (comment.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your review.')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final review = await ReviewsRepository.post(
        product: widget.product,
        rating: _rating,
        comment: comment,
        photoBytes: _photoBytes,
      );
      if (!mounted) return;
      Navigator.of(context).pop(review);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Cannot post review: $error')));
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.of(context).viewInsets.bottom;
    final screenHeight = MediaQuery.of(context).size.height;
    final sheetHeight = screenHeight * 0.72;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: Container(
        height: sheetHeight,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 48,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFBDBDBD),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'What is your rate?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var index = 1; index <= 5; index++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: InkWell(
                          onTap: _loading
                              ? null
                              : () => setState(() => _rating = index),
                          borderRadius: BorderRadius.circular(22),
                          child: Icon(
                            index <= _rating ? Icons.star : Icons.star_border,
                            color: index <= _rating
                                ? const Color(0xFFFFBA49)
                                : const Color(0xFFD0D0D0),
                            size: 42,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 28),
                const Text(
                  'Please share your opinion\nabout the product',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 17,
                    height: 1.18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _comment,
                  minLines: 7,
                  maxLines: 7,
                  textInputAction: TextInputAction.newline,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Your review',
                    hintStyle: const TextStyle(
                      color: Color(0xFFB8B8B8),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(2),
                      borderSide: const BorderSide(color: Color(0xFFEFEFEF)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(2),
                      borderSide: const BorderSide(color: Color(0xFFEFEFEF)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(2),
                      borderSide: const BorderSide(color: AppColors.red),
                    ),
                    contentPadding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 126,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _photoBytes.length + 1,
                    separatorBuilder: (_, index) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      if (index < _photoBytes.length) {
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: Image.memory(
                                _photoBytes[index],
                                width: 88,
                                height: 88,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              right: -8,
                              top: -8,
                              child: InkWell(
                                onTap: _loading
                                    ? null
                                    : () => setState(
                                        () => _photoBytes.removeAt(index),
                                      ),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  width: 22,
                                  height: 22,
                                  decoration: const BoxDecoration(
                                    color: AppColors.text,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      }
                      return _AddReviewPhotoButton(
                        enabled: !_loading && _photoBytes.length < 4,
                        onTap: _pickPhotos,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _loading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.red,
                      disabledBackgroundColor: AppColors.red.withValues(
                        alpha: 0.55,
                      ),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'SEND REVIEW',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddReviewPhotoButton extends StatelessWidget {
  const _AddReviewPhotoButton({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 88,
          child: Column(
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x18000000),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    color: AppColors.red,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.camera_alt,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Add your photos',
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 10,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductDetailHeader extends StatelessWidget {
  const _ProductDetailHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF8F8F8),
      child: SizedBox(
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.chevron_left, size: 26),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 58),
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                onPressed: () {},
                icon: const Icon(Icons.share, size: 21),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductInfoRow extends StatelessWidget {
  const _ProductInfoRow({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {},
      child: Container(
        height: 44,
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFE9E9E9))),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, size: 18, color: AppColors.text),
          ],
        ),
      ),
    );
  }
}

class _RecommendedProductsSection extends StatelessWidget {
  const _RecommendedProductsSection({required this.productsLoad});

  final Future<List<ProductListItem>> productsLoad;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ProductListItem>>(
      future: productsLoad,
      builder: (context, snapshot) {
        final products = snapshot.data ?? const <ProductListItem>[];
        if (products.isEmpty &&
            snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 260,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'You can also like this',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0,
                    ),
                  ),
                ),
                Text(
                  '${products.length} items',
                  style: const TextStyle(
                    color: Color(0xFF9B9B9B),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 254,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: products.length,
                separatorBuilder: (_, index) => const SizedBox(width: 14),
                itemBuilder: (context, index) {
                  return _RecommendedProductCard(item: products[index]);
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RecommendedProductCard extends StatelessWidget {
  const _RecommendedProductCard({required this.item});

  final ProductListItem item;

  @override
  Widget build(BuildContext context) {
    final hasOldPrice = item.oldPrice.isNotEmpty;
    return GestureDetector(
      onTap: () => _openProductDetail(context, item),
      child: SizedBox(
        width: 132,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 132,
                    height: 154,
                    child: _ProductImage(
                      image: item.image,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                _RatingStars(
                  rating: item.rating,
                  reviewCount: item.reviewCount,
                ),
                const SizedBox(height: 3),
                Text(
                  item.brand,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF9B9B9B),
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 14,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    if (hasOldPrice) ...[
                      Text(
                        item.oldPrice,
                        style: const TextStyle(
                          color: Color(0xFF9B9B9B),
                          fontSize: 11,
                          decoration: TextDecoration.lineThrough,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 5),
                    ],
                    Text(
                      item.price,
                      style: TextStyle(
                        color: hasOldPrice ? AppColors.red : AppColors.text,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (item.badge.isNotEmpty)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: item.badge == 'NEW'
                        ? const Color(0xFF222222)
                        : AppColors.red,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    item.badge,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            Positioned(
              right: -2,
              top: 136,
              child: InkWell(
                onTap: () => _showFavoriteSizeSheet(context, item),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x1A000000),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ValueListenableBuilder<int>(
                    valueListenable: FavoritesRepository.changes,
                    builder: (context, value, child) {
                      final favorite = FavoritesRepository.isFavorite(item);
                      return Icon(
                        favorite ? Icons.favorite : Icons.favorite_border,
                        color: favorite
                            ? AppColors.red
                            : const Color(0xFF9B9B9B),
                        size: 20,
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductOptionButton extends StatelessWidget {
  const _ProductOptionButton({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFDADADA)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, size: 18),
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
          items: items
              .map(
                (item) => DropdownMenuItem<String>(
                  value: item,
                  child: Text(item, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _ProductSelectButton extends StatelessWidget {
  const _ProductSelectButton({required this.value, required this.onTap});

  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: const Color(0xFFDADADA)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(Icons.keyboard_arrow_down, size: 18),
          ],
        ),
      ),
    );
  }
}

class _SizeSelectSheet extends StatefulWidget {
  const _SizeSelectSheet({
    required this.selectedSize,
    this.onSelect,
    this.onSubmit,
    this.buttonLabel = 'ADD TO CART',
  });

  final String selectedSize;
  final ValueChanged<String>? onSelect;
  final Future<void> Function(String size)? onSubmit;
  final String buttonLabel;

  static const _sizes = ['XS', 'S', 'M', 'L', 'XL'];

  @override
  State<_SizeSelectSheet> createState() => _SizeSelectSheetState();
}

class _SizeSelectSheetState extends State<_SizeSelectSheet> {
  late String _selectedSize;

  @override
  void initState() {
    super.initState();
    _selectedSize = widget.selectedSize == 'Size' ? 'XS' : widget.selectedSize;
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390),
        child: Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 60,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFC4C4C4),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Center(
                  child: Text(
                    'Select size',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 18,
                  runSpacing: 12,
                  children: _SizeSelectSheet._sizes.map((size) {
                    final selected = _selectedSize == size;
                    return SizedBox(
                      width: 74,
                      height: 36,
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() => _selectedSize = size);
                        },
                        style: OutlinedButton.styleFrom(
                          backgroundColor: selected
                              ? AppColors.red
                              : Colors.white,
                          foregroundColor: selected
                              ? Colors.white
                              : AppColors.text,
                          side: BorderSide(
                            color: selected
                                ? AppColors.red
                                : const Color(0xFFDADADA),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        child: Text(
                          size,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                const Divider(height: 1, color: Color(0xFFE9E9E9)),
                SizedBox(
                  height: 48,
                  child: Row(
                    children: const [
                      Expanded(
                        child: Text(
                          'Size info',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                      Icon(Icons.chevron_right, size: 20),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFE9E9E9)),
                const SizedBox(height: 20),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () async {
                      widget.onSelect?.call(_selectedSize);
                      await widget.onSubmit?.call(_selectedSize);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.red,
                      foregroundColor: Colors.white,
                      elevation: 4,
                      shadowColor: AppColors.red.withValues(alpha: 0.3),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: Text(
                      widget.buttonLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Container(
                    width: 108,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailFavoriteButton extends StatelessWidget {
  const _DetailFavoriteButton({required this.favorite, required this.onTap});

  final bool favorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 40,
        height: 40,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x16000000),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Icon(
          favorite ? Icons.favorite : Icons.favorite_border,
          color: favorite ? AppColors.red : const Color(0xFF9B9B9B),
          size: 19,
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.data});

  final ProductData data;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () =>
          _openProductDetail(context, ProductListItem.fromProductData(data)),
      child: SizedBox(
        width: 132,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 132,
                    height: 154,
                    child: _ProductImage(
                      image: data.image,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                const Row(
                  children: [
                    Icon(Icons.star, color: Color(0xFFFFBA49), size: 12),
                    Icon(Icons.star, color: Color(0xFFFFBA49), size: 12),
                    Icon(Icons.star, color: Color(0xFFFFBA49), size: 12),
                    Icon(Icons.star, color: Color(0xFFFFBA49), size: 12),
                    Icon(Icons.star, color: Color(0xFFFFBA49), size: 12),
                    SizedBox(width: 2),
                    Text(
                      '(10)',
                      style: TextStyle(color: Color(0xFF9B9B9B), fontSize: 9),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  data.brand,
                  style: const TextStyle(
                    color: Color(0xFF9B9B9B),
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  data.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (data.oldPrice.isNotEmpty) ...[
                      Text(
                        data.oldPrice,
                        style: const TextStyle(
                          color: Color(0xFF9B9B9B),
                          fontSize: 11,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      const SizedBox(width: 5),
                    ],
                    Text(
                      data.price,
                      style: TextStyle(
                        color: data.oldPrice.isEmpty
                            ? AppColors.text
                            : AppColors.red,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: data.darkBadge
                      ? const Color(0xFF222222)
                      : AppColors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  data.badge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            Positioned(
              right: -2,
              top: 136,
              child: InkWell(
                onTap: () => _showFavoriteSizeSheet(
                  context,
                  ProductListItem.fromProductData(data),
                ),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x1A000000),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ValueListenableBuilder<int>(
                    valueListenable: FavoritesRepository.changes,
                    builder: (context, value, child) {
                      final item = ProductListItem.fromProductData(data);
                      final favorite = FavoritesRepository.isFavorite(item);
                      return Icon(
                        favorite ? Icons.favorite : Icons.favorite_border,
                        color: favorite
                            ? AppColors.red
                            : const Color(0xFF9B9B9B),
                        size: 20,
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

  static const _categories = [
    CategoryData(
      title: 'New',
      image: 'assets/images/new.png',
      alignment: Alignment.topCenter,
    ),
    CategoryData(
      title: 'Clothes',
      image: 'assets/images/clothes.png',
      alignment: Alignment.center,
    ),
    CategoryData(
      title: 'Shoes',
      image: 'assets/images/shoes.png',
      alignment: Alignment.center,
    ),
    CategoryData(
      title: 'Accesories',
      image: 'assets/images/shop_category_accessories.png',
      alignment: Alignment.center,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Stack(
              children: [
                Column(
                  children: [
                    const _CategoriesHeader(),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 104),
                        child: Column(
                          children: [
                            const _SummerSalesBanner(),
                            const SizedBox(height: 16),
                            for (final category in _categories) ...[
                              _CategoryTile(
                                data: category,
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const CategoryItemsPage(),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 16),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _BottomNavigation(activeIndex: 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoriesHeader extends StatelessWidget {
  const _CategoriesHeader({this.showTabs = true});

  final bool showTabs;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 3,
      shadowColor: const Color(0x1F000000),
      child: Column(
        children: [
          SizedBox(
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.chevron_left, size: 26),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                  ),
                ),
                const Text(
                  'Categories',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.search, size: 22),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (showTabs) const _CategoryTabs(),
        ],
      ),
    );
  }
}

class _ViewAllItemsButton extends StatelessWidget {
  const _ViewAllItemsButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.red,
          foregroundColor: Colors.white,
          elevation: 5,
          shadowColor: AppColors.red.withValues(alpha: 0.32),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
        ),
        child: const Text(
          'VIEW ALL ITEMS',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
          ),
        ),
      ),
    );
  }
}

class CategoryItemsPage extends StatelessWidget {
  const CategoryItemsPage({super.key});

  static const _items = [
    'Tops',
    'Shirts & Blouses',
    'Cardigans & Sweaters',
    'Knitwear',
    'Blazers',
    'Outerwear',
    'Pants',
    'Jeans',
    'Shorts',
    'Skirts',
    'Dresses',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Stack(
              children: [
                Column(
                  children: [
                    const _CategoriesHeader(showTabs: false),
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          const horizontalPadding = 14.0;
                          const topPadding = 8.0;
                          const buttonGap = 8.0;
                          const labelHeight = 15.0;
                          const listGap = 5.0;
                          const itemHeight = 50.0;

                          return Padding(
                            padding: const EdgeInsets.fromLTRB(
                              horizontalPadding,
                              topPadding,
                              horizontalPadding,
                              0,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _ViewAllItemsButton(onPressed: () {}),
                                const SizedBox(height: buttonGap),
                                const SizedBox(
                                  height: labelHeight,
                                  child: Text(
                                    'Choose category',
                                    style: TextStyle(
                                      color: Color(0xFF9B9B9B),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: 0,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: listGap),
                                _CategoryItemList(
                                  items: _items,
                                  itemHeight: itemHeight,
                                  fontSize: 16,
                                  onItemTap: (item) {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            WomenTopsPage(categoryName: item),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _BottomNavigation(activeIndex: 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class WomenTopsPage extends StatefulWidget {
  const WomenTopsPage({super.key, this.categoryName = 'Tops'});

  final String categoryName;

  @override
  State<WomenTopsPage> createState() => _WomenTopsPageState();
}

class _WomenTopsPageState extends State<WomenTopsPage> {
  bool _gridMode = false;
  late String _selectedChip;
  _SortMode _sortMode = _SortMode.none;
  late Future<List<ProductListItem>> _productsLoad;

  String get _title => "Women's ${widget.categoryName.toLowerCase()}";
  List<String> get _chips => _chipsForCategory(widget.categoryName);

  @override
  void initState() {
    super.initState();
    _selectedChip = _chips.first;
    _productsLoad = _loadCategoryProducts();
  }

  @override
  void didUpdateWidget(covariant WomenTopsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.categoryName != widget.categoryName) {
      _selectedChip = _chips.first;
      _productsLoad = _loadCategoryProducts();
    }
  }

  Future<List<ProductListItem>> _loadCategoryProducts() async {
    final products = await _fetchCategoryProducts(includeChip: true);
    if (products.isNotEmpty) {
      return products;
    }
    final categoryProducts = await _fetchCategoryProducts(includeChip: false);
    if (categoryProducts.isNotEmpty) {
      return categoryProducts;
    }
    return const [];
  }

  Future<void> _refreshCategoryProducts() async {
    final nextLoad = _loadCategoryProducts();
    setState(() => _productsLoad = nextLoad);
    await nextLoad;
  }

  Future<List<ProductListItem>> _fetchCategoryProducts({
    required bool includeChip,
  }) async {
    try {
      final uri = Uri.parse('${AuthApi.baseUrl}/api/products').replace(
        queryParameters: {
          'category': widget.categoryName,
          if (includeChip) 'subCategory': _selectedChip,
          if (includeChip) 'sub_category': _selectedChip,
          if (includeChip) 'subcategory': _selectedChip,
          if (includeChip) 'tag': _selectedChip,
          'limit': '10',
        },
      );
      final response = await http
          .get(uri, headers: const {'ngrok-skip-browser-warning': 'true'})
          .timeout(const Duration(seconds: 12));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const [];
      }

      final decoded = jsonDecode(response.body);
      final rawProducts = decoded is List
          ? decoded
          : decoded is Map<String, dynamic>
          ? decoded['products'] ?? decoded['data'] ?? decoded['content']
          : null;
      if (rawProducts is! List) {
        return const [];
      }

      final products = rawProducts
          .whereType<Map<String, dynamic>>()
          .map(ProductListItem.fromJson)
          .take(10)
          .toList();
      return products;
    } catch (_) {
      return const [];
    }
  }

  List<ProductListItem> _sortedProducts(List<ProductListItem> products) {
    final sorted = [...products];
    if (_sortMode == _SortMode.priceLowToHigh) {
      sorted.sort(
        (a, b) => _priceValue(a.price).compareTo(_priceValue(b.price)),
      );
    } else if (_sortMode == _SortMode.priceHighToLow) {
      sorted.sort(
        (a, b) => _priceValue(b.price).compareTo(_priceValue(a.price)),
      );
    }
    return sorted;
  }

  static num _priceValue(String price) {
    return ProductData._priceAsNumber(
          price.replaceAll(RegExp(r'[^0-9.]'), ''),
        ) ??
        0;
  }

  static List<String> _chipsForCategory(String categoryName) {
    final category = categoryName.toLowerCase();
    if (category.contains('outerwear')) {
      return ['Coats', 'Jackets', 'Blazers', 'Parkas'];
    }
    if (category.contains('dress')) {
      return ['Mini', 'Midi', 'Party', 'Summer'];
    }
    if (category.contains('jean')) {
      return ['Skinny', 'Straight', 'Mom', 'Wide'];
    }
    if (category.contains('pant')) {
      return ['Tailored', 'Wide', 'Linen', 'Cargo'];
    }
    if (category.contains('short')) {
      return ['Denim', 'Cotton', 'Bermuda', 'Sport'];
    }
    if (category.contains('skirt')) {
      return ['Mini', 'Midi', 'Denim', 'Pleated'];
    }
    if (category.contains('blazer')) {
      return ['Black', 'Oversized', 'Slim', 'Linen'];
    }
    if (category.contains('knit')) {
      return ['Sweaters', 'Cardigans', 'Rib knit', 'Crop knit'];
    }
    if (category.contains('cardigan') || category.contains('sweater')) {
      return ['Cardigans', 'Sweaters', 'V-neck', 'Oversized'];
    }
    if (category.contains('blouses')) {
      return ['Silk', 'White', 'Printed', 'Office'];
    }
    return ['T-shirts', 'Crop tops', 'Sleeveless', 'Shirts'];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _ProductListTopBar(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Text(
                        _title,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 30,
                          height: 1,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 38,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        itemCount: _chips.length,
                        separatorBuilder: (_, index) =>
                            const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final chip = _chips[index];
                          return _CategoryChip(
                            label: chip,
                            active: chip == _selectedChip,
                            onTap: () {
                              if (chip == _selectedChip) return;
                              setState(() {
                                _selectedChip = chip;
                                _productsLoad = _loadCategoryProducts();
                              });
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    _ProductToolsBar(
                      gridMode: _gridMode,
                      sortMode: _sortMode,
                      onSortSelected: (sortMode) {
                        setState(() => _sortMode = sortMode);
                      },
                      onViewModePressed: () {
                        setState(() {
                          _gridMode = !_gridMode;
                        });
                      },
                    ),
                    Expanded(
                      child: FutureBuilder<List<ProductListItem>>(
                        future: _productsLoad,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }

                          final products = _sortedProducts(
                            snapshot.data ?? const <ProductListItem>[],
                          );
                          if (products.isEmpty) {
                            return RefreshIndicator(
                              onRefresh: _refreshCategoryProducts,
                              child: ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  96,
                                  16,
                                  104,
                                ),
                                children: const [
                                  Center(
                                    child: Text(
                                      'No products found.',
                                      style: TextStyle(
                                        color: Color(0xFF9B9B9B),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          return RefreshIndicator(
                            onRefresh: _refreshCategoryProducts,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: _gridMode
                                  ? GridView.builder(
                                      key: const ValueKey('product-grid'),
                                      physics:
                                          const AlwaysScrollableScrollPhysics(),
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        16,
                                        16,
                                        104,
                                      ),
                                      itemCount: products.length,
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: 2,
                                            crossAxisSpacing: 14,
                                            mainAxisSpacing: 18,
                                            childAspectRatio: 0.58,
                                          ),
                                      itemBuilder: (context, index) {
                                        return _ProductGridCard(
                                          item: products[index],
                                        );
                                      },
                                    )
                                  : ListView.separated(
                                      key: const ValueKey('product-list'),
                                      physics:
                                          const AlwaysScrollableScrollPhysics(),
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        16,
                                        16,
                                        104,
                                      ),
                                      itemCount: products.length,
                                      separatorBuilder: (_, index) =>
                                          const SizedBox(height: 20),
                                      itemBuilder: (context, index) {
                                        return _ProductListCard(
                                          item: products[index],
                                        );
                                      },
                                    ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _BottomNavigation(activeIndex: 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProductListTopBar extends StatelessWidget {
  const _ProductListTopBar();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF8F8F8),
      child: Column(
        children: [
          SizedBox(
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.chevron_left, size: 26),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.search, size: 22),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label, this.active = true, this.onTap});

  final String label;
  final bool active;
  final VoidCallback? onTap;

  double get _width {
    return switch (label) {
      'T-shirts' => 84,
      'Crop tops' => 112,
      'Sleeveless' => 132,
      _ => 102,
    };
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _width,
      height: 36,
      child: Material(
        color: active ? AppColors.text : const Color(0xFF5F5F5F),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProductToolsBar extends StatelessWidget {
  const _ProductToolsBar({
    required this.gridMode,
    required this.sortMode,
    required this.onSortSelected,
    required this.onViewModePressed,
  });

  final bool gridMode;
  final _SortMode sortMode;
  final ValueChanged<_SortMode> onSortSelected;
  final VoidCallback onViewModePressed;

  Future<void> _showSortSheet(BuildContext context) async {
    final selected = await showModalBottomSheet<_SortMode>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.34),
      builder: (_) => _SortBySheet(selectedMode: sortMode),
    );
    if (selected != null) onSortSelected(selected);
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.34),
      builder: (_) => const _FilterSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          InkWell(
            onTap: () => _showFilterSheet(context),
            borderRadius: BorderRadius.circular(4),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Row(
                children: [
                  Icon(Icons.filter_list, size: 18, color: AppColors.text),
                  SizedBox(width: 7),
                  Text(
                    'Filters',
                    style: TextStyle(
                      color: Color(0xFF6E6E6E),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          InkWell(
            onTap: () => _showSortSheet(context),
            borderRadius: BorderRadius.circular(4),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Row(
                children: [
                  Icon(Icons.swap_vert, size: 18, color: AppColors.text),
                  SizedBox(width: 7),
                  Text(
                    'Price: lowest to high',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          InkWell(
            onTap: onViewModePressed,
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                gridMode ? Icons.view_list : Icons.view_module,
                size: 23,
                color: Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet();

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  RangeValues _price = const RangeValues(78, 143);
  int _selectedColor = 0;
  String _selectedSize = 'S';
  String _selectedCategory = 'All';

  static const _colors = [
    Color(0xFF050505),
    Color(0xFFF6F6F6),
    Color(0xFFC92525),
    Color(0xFFC4AAAA),
    Color(0xFFEAC29A),
    Color(0xFF171764),
  ];
  static const _sizes = ['XS', 'S', 'M', 'L', 'XL'];
  static const _categories = ['All', 'Women', 'Men', 'Boys', 'Girls'];

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390),
        child: FractionallySizedBox(
          heightFactor: 0.94,
          child: Material(
            color: const Color(0xFFF8F8F8),
            clipBehavior: Clip.antiAlias,
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  const _FilterHeader(),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _FilterSection(
                            title: 'Price range',
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '\$${_price.start.round()}',
                                      style: const TextStyle(
                                        color: AppColors.text,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      '\$${_price.end.round()}',
                                      style: const TextStyle(
                                        color: AppColors.text,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                RangeSlider(
                                  values: _price,
                                  min: 0,
                                  max: 200,
                                  activeColor: AppColors.red,
                                  inactiveColor: const Color(0xFF9B9B9B),
                                  onChanged: (value) {
                                    setState(() => _price = value);
                                  },
                                ),
                              ],
                            ),
                          ),
                          _FilterSection(
                            title: 'Colors',
                            child: Row(
                              children: List.generate(_colors.length, (index) {
                                final selected = index == _selectedColor;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 16),
                                  child: InkWell(
                                    onTap: () {
                                      setState(() => _selectedColor = index);
                                    },
                                    customBorder: const CircleBorder(),
                                    child: Container(
                                      width: 38,
                                      height: 38,
                                      padding: const EdgeInsets.all(3),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: selected
                                              ? AppColors.red
                                              : Colors.transparent,
                                        ),
                                      ),
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: _colors[index],
                                          shape: BoxShape.circle,
                                          border:
                                              _colors[index] ==
                                                  const Color(0xFFF6F6F6)
                                              ? Border.all(
                                                  color: const Color(
                                                    0xFFE9E9E9,
                                                  ),
                                                )
                                              : null,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                          _FilterSection(
                            title: 'Sizes',
                            child: Wrap(
                              spacing: 12,
                              children: _sizes.map((size) {
                                return _FilterChoiceChip(
                                  label: size,
                                  selected: size == _selectedSize,
                                  onTap: () {
                                    setState(() => _selectedSize = size);
                                  },
                                  compact: true,
                                );
                              }).toList(),
                            ),
                          ),
                          _FilterSection(
                            title: 'Category',
                            child: Wrap(
                              spacing: 14,
                              runSpacing: 12,
                              children: _categories.map((category) {
                                return _FilterChoiceChip(
                                  label: category,
                                  selected: category == _selectedCategory,
                                  onTap: () {
                                    setState(
                                      () => _selectedCategory = category,
                                    );
                                  },
                                );
                              }).toList(),
                            ),
                          ),
                          const _BrandRow(),
                        ],
                      ),
                    ),
                  ),
                  const _FilterActions(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterHeader extends StatelessWidget {
  const _FilterHeader();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF8F8F8),
      elevation: 3,
      shadowColor: const Color(0x1F000000),
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 9, 14, 0),
            child: _StatusBar(),
          ),
          SizedBox(
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.chevron_left, size: 26),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                  ),
                ),
                const Text(
                  'Filters',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterSection extends StatelessWidget {
  const _FilterSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF8F8F8),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _FilterChoiceChip extends StatelessWidget {
  const _FilterChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: compact ? 40 : 86,
      height: 36,
      child: Material(
        color: selected ? AppColors.red : Colors.white,
        borderRadius: BorderRadius.circular(7),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(7),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              border: Border.all(
                color: selected ? AppColors.red : const Color(0xFFE3E3E3),
              ),
            ),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.text,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  letterSpacing: 0,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandRow extends StatelessWidget {
  const _BrandRow();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: () {},
        child: const SizedBox(
          height: 56,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Brand',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'adidas Originals, Jack & Jones, s.Oliver',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFF9B9B9B),
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, size: 22, color: AppColors.text),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterActions extends StatelessWidget {
  const _FilterActions();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 8,
      shadowColor: const Color(0x26000000),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.text,
                      side: const BorderSide(color: AppColors.text),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(19),
                      ),
                    ),
                    child: const Text(
                      'Discard',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.red,
                      foregroundColor: Colors.white,
                      elevation: 4,
                      shadowColor: AppColors.red.withValues(alpha: 0.3),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(19),
                      ),
                    ),
                    child: const Text(
                      'Apply',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SortBySheet extends StatelessWidget {
  const _SortBySheet({required this.selectedMode});

  final _SortMode selectedMode;

  static const _options = [
    ('Popular', _SortMode.none),
    ('Newest', _SortMode.none),
    ('Customer review', _SortMode.none),
    ('Price: lowest to high', _SortMode.priceLowToHigh),
    ('Price: highest to low', _SortMode.priceHighToLow),
  ];

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390),
        child: Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 60,
                  height: 6,
                  decoration: BoxDecoration(
                    color: const Color(0xFF9B9B9B),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Sort by',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 14),
                for (final option in _options)
                  _SortOptionRow(
                    label: option.$1,
                    mode: option.$2,
                    selected:
                        option.$2 != _SortMode.none &&
                        option.$2 == selectedMode,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SortOptionRow extends StatelessWidget {
  const _SortOptionRow({
    required this.label,
    required this.mode,
    required this.selected,
  });

  final String label;
  final _SortMode mode;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.of(context).pop(mode),
      child: Container(
        height: 48,
        width: double.infinity,
        color: selected ? AppColors.red : Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.text,
            fontSize: 14,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            letterSpacing: 0,
          ),
        ),
      ),
    );
  }
}

class ProductListItem {
  const ProductListItem({
    required this.image,
    required this.name,
    required this.brand,
    required this.price,
    required this.rating,
    required this.reviewCount,
    this.id,
    this.oldPrice = '',
    this.badge = '',
    this.favorite = false,
  });

  factory ProductListItem.fromJson(Map<String, dynamic> json) {
    final salePrice =
        ProductData._priceAsNumber(json['salePrice'] ?? json['price']) ?? 0;
    final comparePrice = ProductData._priceAsNumber(
      json['comparePrice'] ?? json['oldPrice'],
    );
    final productName =
        json['productName'] as String? ?? json['name'] as String? ?? 'Product';
    final brand =
        json['brand'] as String? ??
        ProductData._brandForProduct(productName) ??
        _categoryBrand(json) ??
        'Fashion';
    final rating = ProductData._priceAsNumber(json['rating'])?.round() ?? 4;
    final reviews =
        ProductData._priceAsNumber(
          json['reviewCount'] ?? json['reviews'],
        )?.round() ??
        3;

    return ProductListItem(
      id: (json['id'] ?? json['productId'] ?? json['_id'])?.toString(),
      image: json['image'] as String? ?? json['imageUrl'] as String? ?? '',
      name: productName,
      brand: brand,
      price: ProductData._formatPrice(salePrice),
      oldPrice: comparePrice != null && comparePrice > salePrice
          ? ProductData._formatPrice(comparePrice)
          : '',
      badge: comparePrice != null && comparePrice > salePrice
          ? ProductData._saleBadge(salePrice, comparePrice)
          : '',
      rating: rating.clamp(0, 5).toInt(),
      reviewCount: reviews,
    );
  }

  factory ProductListItem.fromProductData(ProductData data) {
    return ProductListItem(
      id: data.id,
      image: data.image,
      name: data.name,
      brand: data.brand,
      price: data.price,
      oldPrice: data.oldPrice,
      badge: data.badge,
      rating: data.rating,
      reviewCount: data.reviewCount,
    );
  }

  final String image;
  final String name;
  final String brand;
  final String price;
  final int rating;
  final int reviewCount;
  final String? id;
  final String oldPrice;
  final String badge;
  final bool favorite;

  ProductListItem copyWith({
    String? image,
    String? name,
    String? brand,
    String? price,
    int? rating,
    int? reviewCount,
    String? id,
    String? oldPrice,
    String? badge,
    bool? favorite,
  }) {
    return ProductListItem(
      id: id ?? this.id,
      image: image ?? this.image,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      price: price ?? this.price,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      oldPrice: oldPrice ?? this.oldPrice,
      badge: badge ?? this.badge,
      favorite: favorite ?? this.favorite,
    );
  }

  static String? _categoryBrand(Map<String, dynamic> json) {
    final categories = json['categories'];
    if (categories is List && categories.isNotEmpty) {
      final firstCategory = categories.first;
      if (firstCategory is Map<String, dynamic>) {
        return firstCategory['categoryName'] as String?;
      }
    }
    return null;
  }
}

class ProductReview {
  const ProductReview({
    this.id,
    required this.author,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.avatarUrl = '',
    this.photoUrls = const [],
    this.photoBytes = const [],
  });

  factory ProductReview.fromJson(Map<String, dynamic> json) {
    final user = json['user'] ?? json['author'] ?? json['customer'];
    final userJson = user is Map<String, dynamic> ? user : null;
    final rawDate = json['createdAt'] ?? json['date'] ?? json['reviewDate'];
    final rawPhotos =
        json['photos'] ??
        json['photoUrls'] ??
        json['imageUrls'] ??
        json['images'] ??
        json['reviewImages'] ??
        json['media'];
    final photos = <String>[];
    final photoBytes = <Uint8List>[];
    final photoValues = rawPhotos is List
        ? rawPhotos
        : rawPhotos is String && rawPhotos.isNotEmpty
        ? [rawPhotos]
        : const [];
    for (final photo in photoValues) {
      final value = _photoValue(photo);
      if (value.isEmpty) continue;
      final bytes = _decodeDataPhoto(value);
      if (bytes == null) {
        photos.add(value);
      } else {
        photoBytes.add(bytes);
      }
    }

    return ProductReview(
      id: (json['id'] ?? json['reviewId'] ?? json['_id'])?.toString(),
      author:
          json['authorName'] as String? ??
          json['name'] as String? ??
          userJson?['fullName'] as String? ??
          userJson?['name'] as String? ??
          userJson?['email'] as String? ??
          'Customer',
      rating:
          (ProductData._priceAsNumber(
                    json['rating'] ?? json['stars'],
                  )?.round() ??
                  5)
              .clamp(1, 5)
              .toInt(),
      comment:
          json['comment'] as String? ??
          json['content'] as String? ??
          json['review'] as String? ??
          '',
      createdAt: rawDate is String
          ? DateTime.tryParse(rawDate) ?? DateTime.now()
          : DateTime.now(),
      avatarUrl:
          json['avatarUrl'] as String? ??
          userJson?['avatarUrl'] as String? ??
          userJson?['imageUrl'] as String? ??
          '',
      photoUrls: photos,
      photoBytes: photoBytes,
    );
  }

  final String? id;
  final String author;
  final int rating;
  final String comment;
  final DateTime createdAt;
  final String avatarUrl;
  final List<String> photoUrls;
  final List<Uint8List> photoBytes;

  bool get hasPhoto => photoUrls.isNotEmpty || photoBytes.isNotEmpty;

  static Uint8List? _decodeDataPhoto(String value) {
    if (!value.startsWith('data:image/')) return null;
    final commaIndex = value.indexOf(',');
    if (commaIndex < 0 || commaIndex == value.length - 1) return null;
    try {
      return base64Decode(value.substring(commaIndex + 1));
    } catch (_) {
      return null;
    }
  }

  static String _photoValue(Object? photo) {
    if (photo is Map<String, dynamic>) {
      return (photo['url'] ??
                  photo['imageUrl'] ??
                  photo['photoUrl'] ??
                  photo['path'] ??
                  photo['src'])
              ?.toString() ??
          '';
    }
    return photo?.toString() ?? '';
  }

  String get displayDate {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final month = months[createdAt.month - 1];
    return '$month ${createdAt.day}, ${createdAt.year}';
  }
}

class ProductReviewsSummary {
  const ProductReviewsSummary({
    required this.averageRating,
    required this.totalRatings,
    required this.distribution,
    required this.reviews,
    this.currentUserReviewed = false,
  });

  factory ProductReviewsSummary.fromProduct(ProductListItem product) {
    return ProductReviewsSummary(
      averageRating: product.rating.toDouble(),
      totalRatings: product.reviewCount,
      distribution: {
        5: product.rating >= 5 ? product.reviewCount : 0,
        4: product.rating == 4 ? product.reviewCount : 0,
        3: product.rating == 3 ? product.reviewCount : 0,
        2: product.rating == 2 ? product.reviewCount : 0,
        1: product.rating <= 1 ? product.reviewCount : 0,
      },
      reviews: const [],
      currentUserReviewed: false,
    );
  }

  factory ProductReviewsSummary.fromReviews(
    ProductListItem product,
    List<ProductReview> reviews,
    Map<String, dynamic>? raw, {
    bool? currentUserReviewed,
  }) {
    final distribution = <int, int>{
      for (var stars = 1; stars <= 5; stars++) stars: 0,
    };
    var ratingTotal = 0;
    for (final review in reviews) {
      distribution[review.rating] = (distribution[review.rating] ?? 0) + 1;
      ratingTotal += review.rating;
    }

    final rawDistribution =
        raw?['distribution'] ?? raw?['ratingDistribution'] ?? raw?['ratings'];
    if (rawDistribution is Map) {
      for (var stars = 1; stars <= 5; stars++) {
        final value = rawDistribution['$stars'] ?? rawDistribution[stars];
        final count = ProductData._priceAsNumber(value)?.round();
        if (count != null) distribution[stars] = count;
      }
    }

    final rawAverage = ProductData._priceAsNumber(
      raw?['averageRating'] ?? raw?['rating'] ?? raw?['average'],
    );
    final average =
        rawAverage ??
        (reviews.isEmpty
            ? product.rating.toDouble()
            : ratingTotal / reviews.length);
    final rawTotal = ProductData._priceAsNumber(
      raw?['totalRatings'] ?? raw?['reviewCount'] ?? raw?['totalReviews'],
    );
    final rawCurrentUserReviewed =
        raw?['currentUserReviewed'] ??
        raw?['hasCurrentUserReviewed'] ??
        raw?['reviewedByCurrentUser'] ??
        raw?['userReviewed'];

    return ProductReviewsSummary(
      averageRating: average.clamp(0, 5).toDouble(),
      totalRatings: rawTotal?.round() ?? reviews.length,
      distribution: distribution,
      reviews: reviews,
      currentUserReviewed:
          currentUserReviewed ??
          (rawCurrentUserReviewed is bool ? rawCurrentUserReviewed : false),
    );
  }

  final double averageRating;
  final int totalRatings;
  final Map<int, int> distribution;
  final List<ProductReview> reviews;
  final bool currentUserReviewed;

  int get totalReviews => reviews.length;

  ProductReviewsSummary copyWith({bool? currentUserReviewed}) {
    return ProductReviewsSummary(
      averageRating: averageRating,
      totalRatings: totalRatings,
      distribution: distribution,
      reviews: reviews,
      currentUserReviewed: currentUserReviewed ?? this.currentUserReviewed,
    );
  }
}

class ReviewsRepository {
  ReviewsRepository._();

  static final Map<String, List<ProductReview>> _localReviews = {};

  static Future<Map<String, String>> _headers() async {
    final token = await TokenStore.getToken();
    return {
      'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': 'true',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Uri _reviewsUri(
    ProductListItem product, {
    bool withPhotoOnly = false,
  }) {
    if (product.id?.isNotEmpty == true) {
      return Uri.parse(
        '${AuthApi.baseUrl}/api/products/${product.id}/reviews',
      ).replace(
        queryParameters: {
          if (withPhotoOnly) 'withPhoto': 'true',
          if (withPhotoOnly) 'withPhotos': 'true',
        },
      );
    }
    return Uri.parse('${AuthApi.baseUrl}/api/reviews').replace(
      queryParameters: {
        'productName': product.name,
        'brand': product.brand,
        if (withPhotoOnly) 'withPhoto': 'true',
        if (withPhotoOnly) 'withPhotos': 'true',
      },
    );
  }

  static Future<ProductReviewsSummary> load(
    ProductListItem product, {
    bool withPhotoOnly = false,
  }) async {
    try {
      final response = await http
          .get(
            _reviewsUri(product, withPhotoOnly: withPhotoOnly),
            headers: await _headers(),
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final localReviews = withPhotoOnly
            ? _localReviewsFor(
                product,
              ).where((review) => review.hasPhoto).toList()
            : _localReviewsFor(product);
        return ProductReviewsSummary.fromReviews(product, localReviews, null);
      }

      final decoded = jsonDecode(response.body);
      final rawMap = decoded is Map<String, dynamic> ? decoded : null;
      final rawReviews = decoded is List
          ? decoded
          : rawMap?['reviews'] ?? rawMap?['data'] ?? rawMap?['content'];
      final serverReviews = rawReviews is List
          ? rawReviews
                .whereType<Map<String, dynamic>>()
                .map(ProductReview.fromJson)
                .where((review) => review.comment.trim().isNotEmpty)
                .toList()
          : const <ProductReview>[];
      final reviews = _mergeReviews(product, serverReviews);
      return ProductReviewsSummary.fromReviews(
        product,
        withPhotoOnly
            ? reviews.where((review) => review.hasPhoto).toList()
            : reviews,
        rawMap,
      );
    } catch (_) {
      final localReviews = withPhotoOnly
          ? _localReviewsFor(
              product,
            ).where((review) => review.hasPhoto).toList()
          : _localReviewsFor(product);
      return ProductReviewsSummary.fromReviews(product, localReviews, null);
    }
  }

  static Future<ProductReview> post({
    required ProductListItem product,
    required int rating,
    required String comment,
    List<Uint8List> photoBytes = const [],
  }) async {
    final email = await TokenStore.getEmail();
    final review = ProductReview(
      author: email?.isNotEmpty == true ? email! : 'You',
      rating: rating,
      comment: comment,
      createdAt: DateTime.now(),
      photoBytes: List<Uint8List>.from(photoBytes),
    );
    final photoUrls = _photoDataUrls(photoBytes);

    final body = {
      if (product.id != null) 'productId': product.id,
      if (product.id != null) 'product': {'id': product.id},
      'productName': product.name,
      'brand': product.brand,
      'rating': rating,
      'stars': rating,
      'comment': comment,
      'content': comment,
      'photoCount': photoBytes.length,
      'photoUrls': photoUrls,
      'photos': photoUrls,
      'images': photoUrls,
    };
    final endpoints = _postUris(product);
    String? lastError;
    for (final uri in endpoints) {
      try {
        final response = await http
            .post(uri, headers: await _headers(), body: jsonEncode(body))
            .timeout(const Duration(seconds: 12));
        if (response.statusCode >= 200 && response.statusCode < 300) {
          final savedReview = _reviewFromResponse(response.body, review);
          _addLocal(product, savedReview);
          return savedReview;
        }
        final preview = response.body.length > 140
            ? response.body.substring(0, 140)
            : response.body;
        lastError = '${response.statusCode}: $preview';
      } catch (error) {
        lastError = error.toString();
        continue;
      }
    }
    throw Exception(lastError ?? 'Review post failed.');
  }

  static List<String> _photoDataUrls(List<Uint8List> photoBytes) {
    return photoBytes
        .map((bytes) => 'data:image/jpeg;base64,${base64Encode(bytes)}')
        .toList();
  }

  static ProductReview _reviewFromResponse(
    String responseBody,
    ProductReview fallback,
  ) {
    if (responseBody.trim().isEmpty) return fallback;
    try {
      final decoded = jsonDecode(responseBody);
      if (decoded is Map<String, dynamic>) {
        final rawReview = decoded['review'] ?? decoded['data'] ?? decoded;
        if (rawReview is Map<String, dynamic>) {
          return ProductReview.fromJson(rawReview);
        }
      }
    } catch (_) {
      return fallback;
    }
    return fallback;
  }

  static List<Uri> _postUris(ProductListItem product) {
    final uris = <Uri>[];
    if (product.id?.isNotEmpty == true) {
      uris.add(
        Uri.parse('${AuthApi.baseUrl}/api/products/${product.id}/reviews'),
      );
    }
    uris.add(Uri.parse('${AuthApi.baseUrl}/api/reviews'));
    uris.add(Uri.parse('${AuthApi.baseUrl}/api/product-reviews'));
    return uris;
  }

  static String _keyFor(ProductListItem product) {
    return product.id?.isNotEmpty == true
        ? 'id:${product.id}'
        : 'name:${product.brand}:${product.name}';
  }

  static List<ProductReview> _localReviewsFor(ProductListItem product) {
    return List<ProductReview>.from(
      _localReviews[_keyFor(product)] ?? const [],
    );
  }

  static void _addLocal(ProductListItem product, ProductReview review) {
    final key = _keyFor(product);
    final reviews = _localReviews.putIfAbsent(key, () => []);
    final exists = reviews.any((item) => _sameReview(item, review));
    if (!exists) {
      reviews.insert(0, review);
    }
  }

  static List<ProductReview> _mergeReviews(
    ProductListItem product,
    List<ProductReview> serverReviews,
  ) {
    final merged = _localReviewsFor(product);
    for (final review in serverReviews) {
      final exists = merged.any((item) => _sameReview(item, review));
      if (!exists) {
        merged.add(review);
      }
    }
    return merged;
  }

  static bool _sameReview(ProductReview left, ProductReview right) {
    if (left.id?.isNotEmpty == true && right.id?.isNotEmpty == true) {
      return left.id == right.id;
    }
    return left.author == right.author &&
        left.rating == right.rating &&
        left.comment == right.comment;
  }
}

class FavoriteItem {
  const FavoriteItem({
    required this.product,
    required this.size,
    this.color = 'Black',
    this.soldOut = false,
  });

  factory FavoriteItem.fromJson(Map<String, dynamic> json) {
    final productJson = json['product'];
    final product = productJson is Map<String, dynamic>
        ? ProductListItem.fromJson(productJson)
        : ProductListItem.fromJson(json);

    return FavoriteItem(
      product: product,
      size: json['selectedSize'] as String? ?? json['size'] as String? ?? 'S',
      color:
          json['selectedColor'] as String? ??
          json['color'] as String? ??
          'Black',
      soldOut: json['soldOut'] as bool? ?? false,
    );
  }

  final ProductListItem product;
  final String size;
  final String color;
  final bool soldOut;

  Map<String, dynamic> toJson() {
    return {
      if (product.id != null) 'productId': product.id,
      if (product.id != null) 'id': product.id,
      'productName': product.name,
      'name': product.name,
      'brand': product.brand,
      'price': product.price.replaceAll('\$', ''),
      'image': product.image,
      'imageUrl': product.image,
      'rating': product.rating,
      'reviewCount': product.reviewCount,
      'size': size,
      'color': color,
      'selectedSize': size,
      'selectedColor': color,
    };
  }
}

class FavoritesRepository {
  FavoritesRepository._();

  static final Set<String> _favoriteKeys = {};
  static final List<FavoriteItem> _localItems = [];
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static List<FavoriteItem> get localItems => List.unmodifiable(_localItems);

  static bool isFavorite(ProductListItem product) {
    return _favoriteKeys.contains(_keyFor(product));
  }

  static Future<Map<String, String>> _headers() async {
    final token = await TokenStore.getToken();
    return {
      'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': 'true',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<void> add(FavoriteItem item) async {
    _addLocal(item);
    final productId = item.product.id;
    if (productId == null || productId.isEmpty) {
      return;
    }
    try {
      final uri = Uri.parse('${AuthApi.baseUrl}/api/favorites/$productId');
      final response = await http
          .post(uri, headers: await _headers(), body: jsonEncode(item.toJson()))
          .timeout(const Duration(seconds: 12));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return;
      }
    } catch (_) {
      return;
    }
  }

  static Future<void> remove(FavoriteItem item) async {
    _removeLocal(item);
    final productId = item.product.id;
    if (productId == null || productId.isEmpty) {
      return;
    }
    try {
      final uri = Uri.parse('${AuthApi.baseUrl}/api/favorites/$productId');
      final response = await http
          .delete(uri, headers: await _headers())
          .timeout(const Duration(seconds: 12));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return;
      }
    } catch (_) {
      return;
    }
  }

  static Future<List<FavoriteItem>> load() async {
    try {
      final uri = Uri.parse('${AuthApi.baseUrl}/api/favorites');
      final response = await http
          .get(uri, headers: await _headers())
          .timeout(const Duration(seconds: 12));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final rawItems = decoded is List
            ? decoded
            : decoded is Map<String, dynamic>
            ? decoded['favorites'] ?? decoded['data'] ?? decoded['content']
            : null;
        if (rawItems is List) {
          final items = rawItems
              .whereType<Map<String, dynamic>>()
              .map(FavoriteItem.fromJson)
              .toList();
          _favoriteKeys.clear();
          for (final item in _localItems) {
            _markFavorite(item.product, notify: false);
          }
          for (final item in items) {
            _markFavorite(item.product, notify: false);
          }
          _mergeLocalItems(items);
          changes.value++;
          return _localItems;
        }
      }
    } catch (_) {
      changes.value++;
    }
    return _localItems;
  }

  static void _addLocal(FavoriteItem item) {
    final key = _keyFor(item.product);
    final existingIndex = _localItems.indexWhere(
      (localItem) => _keyFor(localItem.product) == key,
    );
    if (existingIndex >= 0) {
      _localItems[existingIndex] = item;
    } else {
      _localItems.add(item);
    }
    _markFavorite(item.product);
  }

  static void _mergeLocalItems(List<FavoriteItem> items) {
    for (final item in items) {
      final key = _keyFor(item.product);
      final exists = _localItems.any(
        (localItem) => _keyFor(localItem.product) == key,
      );
      if (!exists) {
        _localItems.add(item);
      }
    }
  }

  static void _removeLocal(FavoriteItem item) {
    final key = _keyFor(item.product);
    _localItems.removeWhere((localItem) => _keyFor(localItem.product) == key);
    _favoriteKeys.remove(key);
    changes.value++;
  }

  static void _markFavorite(ProductListItem product, {bool notify = true}) {
    _favoriteKeys.add(_keyFor(product));
    if (notify) changes.value++;
  }

  static String _keyFor(ProductListItem product) {
    return product.id?.isNotEmpty == true
        ? 'id:${product.id}'
        : 'name:${product.brand}:${product.name}';
  }
}

class BagItem {
  const BagItem({
    this.id,
    required this.product,
    required this.size,
    this.color = 'Black',
    this.quantity = 1,
  });

  factory BagItem.fromJson(Map<String, dynamic> json) {
    final productJson = json['product'];
    final product = productJson is Map<String, dynamic>
        ? ProductListItem.fromJson(productJson)
        : ProductListItem.fromJson(json);

    return BagItem(
      id: (json['id'] ?? json['bagItemId'])?.toString(),
      product: product,
      size: json['selectedSize'] as String? ?? json['size'] as String? ?? 'S',
      color:
          json['selectedColor'] as String? ??
          json['color'] as String? ??
          'Black',
      quantity: ProductData._priceAsNumber(json['quantity'])?.round() ?? 1,
    );
  }

  final String? id;
  final ProductListItem product;
  final String size;
  final String color;
  final int quantity;

  BagItem copyWith({int? quantity}) {
    return BagItem(
      id: id,
      product: product,
      size: size,
      color: color,
      quantity: quantity ?? this.quantity,
    );
  }

  num get unitPrice =>
      ProductData._priceAsNumber(product.price.replaceAll('\$', '')) ?? 0;

  num get totalPrice => unitPrice * quantity;

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'bagItemId': id,
      if (product.id != null) 'productId': product.id,
      if (product.id != null) 'id': product.id,
      'productName': product.name,
      'name': product.name,
      'brand': product.brand,
      'price': product.price.replaceAll('\$', ''),
      'image': product.image,
      'imageUrl': product.image,
      'size': size,
      'color': color,
      'selectedSize': size,
      'selectedColor': color,
      'quantity': quantity,
    };
  }
}

class BagRepository {
  BagRepository._();

  static final List<BagItem> _localItems = [];
  static final Set<String> _deletedKeys = {};
  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static List<BagItem> get localItems => List.unmodifiable(_localItems);

  static Future<Map<String, String>> _headers() async {
    final token = await TokenStore.getToken();
    return {
      'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': 'true',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<void> add(BagItem item) async {
    _addLocal(item);
    final productId = item.product.id;
    if (productId == null || productId.isEmpty) {
      return;
    }
    try {
      final uri = Uri.parse('${AuthApi.baseUrl}/api/bag/$productId');
      final response = await http
          .post(uri, headers: await _headers(), body: jsonEncode(item.toJson()))
          .timeout(const Duration(seconds: 12));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return;
      }
    } catch (_) {
      return;
    }
  }

  static Future<List<BagItem>> load() async {
    try {
      final uri = Uri.parse('${AuthApi.baseUrl}/api/bag');
      final response = await http
          .get(uri, headers: await _headers())
          .timeout(const Duration(seconds: 12));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final rawItems = decoded is List
            ? decoded
            : decoded is Map<String, dynamic>
            ? decoded['bag'] ?? decoded['items'] ?? decoded['data']
            : null;
        if (rawItems is List) {
          final items = rawItems
              .whereType<Map<String, dynamic>>()
              .map(BagItem.fromJson)
              .toList();
          _mergeLocalItems(items);
          return _localItems;
        }
      }
    } catch (_) {
      changes.value++;
    }
    return _localItems;
  }

  static Future<void> remove(BagItem item) async {
    _removeLocal(item);
    final bagItemId = item.id;
    if (bagItemId == null || bagItemId.isEmpty) {
      return;
    }
    try {
      final uri = Uri.parse('${AuthApi.baseUrl}/api/bag/items/$bagItemId');
      final response = await http
          .delete(uri, headers: await _headers())
          .timeout(const Duration(seconds: 12));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return;
      }
    } catch (_) {
      return;
    }
  }

  static void _addLocal(BagItem item) {
    final key = _itemKey(item);
    _deletedKeys.remove(key);
    final existingIndex = _localItems.indexWhere(
      (localItem) => _itemKey(localItem) == key,
    );
    if (existingIndex >= 0) {
      final existing = _localItems[existingIndex];
      _localItems[existingIndex] = existing.copyWith(
        quantity: existing.quantity + item.quantity,
      );
    } else {
      _localItems.add(item);
    }
    changes.value++;
  }

  static void _removeLocal(BagItem item) {
    final key = _itemKey(item);
    _deletedKeys.add(key);
    _localItems.removeWhere((localItem) => _itemKey(localItem) == key);
    changes.value++;
  }

  static void _mergeLocalItems(List<BagItem> items) {
    for (final item in items) {
      final key = _itemKey(item);
      if (_deletedKeys.contains(key)) {
        continue;
      }
      final existingIndex = _localItems.indexWhere(
        (localItem) => _itemKey(localItem) == key,
      );
      if (existingIndex >= 0) {
        _localItems[existingIndex] = item;
      } else {
        _localItems.add(item);
      }
    }
    changes.value++;
  }

  static String _itemKey(BagItem item) {
    return '${FavoritesRepository._keyFor(item.product)}:${item.size}:${item.color}';
  }
}

Future<void> _addProductToBag(BuildContext context, BagItem item) async {
  try {
    await BagRepository.add(item);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${item.product.name} added to bag.')),
    );
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Cannot add to bag right now.')),
    );
  }
}

class _ProductImage extends StatelessWidget {
  const _ProductImage({required this.image, required this.fit, this.alignment});

  final String image;
  final BoxFit fit;
  final Alignment? alignment;

  @override
  Widget build(BuildContext context) {
    final resolvedAlignment = alignment ?? Alignment.center;
    final source = _resolveSource(image);
    if (source.isEmpty) {
      return _ProductImagePlaceholder(fit: fit);
    }
    if (source.startsWith('http://') || source.startsWith('https://')) {
      return _NetworkProductImage(
        source,
        fit: fit,
        alignment: resolvedAlignment,
      );
    }

    return Image.asset(
      source,
      fit: fit,
      alignment: resolvedAlignment,
      errorBuilder: (context, error, stackTrace) =>
          _ProductImagePlaceholder(fit: fit),
    );
  }

  static String _resolveSource(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return _resolveAbsoluteUrl(trimmed);
    }
    if (trimmed.startsWith('assets/')) {
      return trimmed;
    }
    if (trimmed.startsWith('/')) {
      return '${AuthApi.baseUrl}$trimmed';
    }
    return '${AuthApi.baseUrl}/$trimmed';
  }

  static String _resolveAbsoluteUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || !_isLocalBackendHost(uri.host)) {
      return value;
    }

    final baseUri = Uri.parse(AuthApi.baseUrl);
    return baseUri.replace(path: uri.path, query: uri.query).toString();
  }

  static bool _isLocalBackendHost(String host) {
    return host == 'localhost' || host == '127.0.0.1' || host == '10.0.2.2';
  }

  static Map<String, String>? _networkImageHeaders(String source) {
    final host = Uri.tryParse(source)?.host ?? '';
    if (host.contains('ngrok')) {
      return const {'ngrok-skip-browser-warning': 'true'};
    }
    return null;
  }
}

class _NetworkProductImage extends StatefulWidget {
  const _NetworkProductImage(
    this.source, {
    required this.fit,
    required this.alignment,
  });

  final String source;
  final BoxFit fit;
  final Alignment alignment;

  @override
  State<_NetworkProductImage> createState() => _NetworkProductImageState();
}

class _NetworkProductImageState extends State<_NetworkProductImage> {
  late Future<Uint8List> _imageLoad;

  @override
  void initState() {
    super.initState();
    _imageLoad = _loadImage();
  }

  @override
  void didUpdateWidget(covariant _NetworkProductImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) {
      _imageLoad = _loadImage();
    }
  }

  Future<Uint8List> _loadImage() async {
    final response = await http
        .get(
          Uri.parse(widget.source),
          headers: _ProductImage._networkImageHeaders(widget.source),
        )
        .timeout(const Duration(seconds: 12));
    final contentType = response.headers['content-type'] ?? '';
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        !contentType.toLowerCase().startsWith('image/')) {
      throw StateError(
        'Image request returned ${response.statusCode} $contentType',
      );
    }
    return response.bodyBytes;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _imageLoad,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null || snapshot.hasError) {
          return _ProductImagePlaceholder(fit: widget.fit);
        }

        return Image.memory(
          bytes,
          fit: widget.fit,
          alignment: widget.alignment,
          gaplessPlayback: true,
          errorBuilder: (context, error, stackTrace) =>
              _ProductImagePlaceholder(fit: widget.fit),
        );
      },
    );
  }
}

class _ProductImagePlaceholder extends StatelessWidget {
  const _ProductImagePlaceholder({required this.fit});

  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFE9E9E9),
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_not_supported_outlined,
        color: Color(0xFF9B9B9B),
      ),
    );
  }
}

class _ProductListCard extends StatelessWidget {
  const _ProductListCard({required this.item});

  final ProductListItem item;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 112,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            clipBehavior: Clip.antiAlias,
            elevation: 2,
            shadowColor: const Color(0x19000000),
            child: InkWell(
              onTap: () => _openProductDetail(context, item),
              child: Row(
                children: [
                  SizedBox(
                    width: 112,
                    height: 112,
                    child: _ProductImage(
                      image: item.image,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 16,
                              height: 1,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.brand,
                            style: const TextStyle(
                              color: Color(0xFF9B9B9B),
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _RatingStars(
                            rating: item.rating,
                            reviewCount: item.reviewCount,
                          ),
                          const Spacer(),
                          Text(
                            item.price,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0,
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
          Positioned(
            right: -2,
            bottom: -10,
            child: InkWell(
              onTap: () => _showFavoriteSizeSheet(context, item),
              borderRadius: BorderRadius.circular(19),
              child: Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x1A000000),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: ValueListenableBuilder<int>(
                  valueListenable: FavoritesRepository.changes,
                  builder: (context, value, child) {
                    final favorite = FavoritesRepository.isFavorite(item);
                    return Icon(
                      favorite ? Icons.favorite : Icons.favorite_border,
                      color: favorite ? AppColors.red : const Color(0xFF9B9B9B),
                      size: 19,
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductGridCard extends StatelessWidget {
  const _ProductGridCard({required this.item});

  final ProductListItem item;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _openProductDetail(context, item),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            _ProductImage(
                              image: item.image,
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                            ),
                            if (item.badge.isNotEmpty)
                              Positioned(
                                top: 8,
                                left: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.red,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    item.badge,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      right: -2,
                      bottom: -19,
                      child: InkWell(
                        onTap: () => _showFavoriteSizeSheet(context, item),
                        borderRadius: BorderRadius.circular(19),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x1A000000),
                                blurRadius: 10,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ValueListenableBuilder<int>(
                            valueListenable: FavoritesRepository.changes,
                            builder: (context, value, child) {
                              final favorite = FavoritesRepository.isFavorite(
                                item,
                              );
                              return Icon(
                                favorite
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: favorite
                                    ? AppColors.red
                                    : const Color(0xFF9B9B9B),
                                size: 19,
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 7),
              _RatingStars(rating: item.rating, reviewCount: item.reviewCount),
              const SizedBox(height: 3),
              Text(
                item.brand,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF9B9B9B),
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 15,
                  height: 1.05,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  if (item.oldPrice.isNotEmpty) ...[
                    Text(
                      item.oldPrice,
                      style: const TextStyle(
                        color: Color(0xFF9B9B9B),
                        fontSize: 12,
                        decoration: TextDecoration.lineThrough,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 5),
                  ],
                  Text(
                    item.price,
                    style: TextStyle(
                      color: item.oldPrice.isEmpty
                          ? AppColors.text
                          : AppColors.red,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class BagPage extends StatefulWidget {
  const BagPage({super.key});

  @override
  State<BagPage> createState() => _BagPageState();
}

class _BagPageState extends State<BagPage> {
  late Future<List<BagItem>> _bagLoad;
  String _promoCode = '';

  @override
  void initState() {
    super.initState();
    _bagLoad = BagRepository.load();
  }

  Future<void> _refresh() async {
    final next = BagRepository.load();
    setState(() => _bagLoad = next);
    await next;
  }

  Future<void> _showLocalBag() async {
    setState(() {
      _bagLoad = Future.value(BagRepository.localItems);
    });
  }

  Future<void> _showPromoCodes() async {
    final selectedCode = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _PromoCodesSheet(),
    );
    if (selectedCode == null || !mounted) return;
    setState(() => _promoCode = selectedCode);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _BagTopBar(),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Text(
                        'My Bag',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 30,
                          height: 1,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: FutureBuilder<List<BagItem>>(
                        future: _bagLoad,
                        builder: (context, snapshot) {
                          final items = snapshot.data ?? const [];
                          final total = items.fold<num>(
                            0,
                            (sum, item) => sum + item.totalPrice,
                          );
                          return RefreshIndicator(
                            onRefresh: _refresh,
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                0,
                                16,
                                188,
                              ),
                              children: [
                                if (items.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 80),
                                    child: Center(
                                      child: Text(
                                        'Your bag is empty.',
                                        style: TextStyle(
                                          color: Color(0xFF9B9B9B),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  for (final item in items) ...[
                                    _BagProductCard(
                                      item: item,
                                      onChanged: _showLocalBag,
                                    ),
                                    const SizedBox(height: 16),
                                  ],
                                _PromoCodeField(
                                  code: _promoCode,
                                  onPressed: _showPromoCodes,
                                  onClear: () =>
                                      setState(() => _promoCode = ''),
                                ),
                                const SizedBox(height: 24),
                                _BagTotalRow(total: total),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 94,
                  child: FutureBuilder<List<BagItem>>(
                    future: _bagLoad,
                    builder: (context, snapshot) {
                      final items = snapshot.data ?? const <BagItem>[];
                      final total = items.fold<num>(
                        0,
                        (sum, item) => sum + item.totalPrice,
                      );
                      return SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: items.isEmpty
                              ? null
                              : () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          CheckoutPage(orderTotal: total),
                                    ),
                                  );
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.red,
                            disabledBackgroundColor: const Color(0xFFDADADA),
                            foregroundColor: Colors.white,
                            elevation: 4,
                            shadowColor: AppColors.red.withValues(alpha: 0.3),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: const Text(
                            'CHECK OUT',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _BottomNavigation(activeIndex: 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BagTopBar extends StatelessWidget {
  const _BagTopBar();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Align(
        alignment: Alignment.centerRight,
        child: IconButton(
          onPressed: () {},
          icon: const Icon(Icons.search, size: 22),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        ),
      ),
    );
  }
}

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key, required this.orderTotal});

  final num orderTotal;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  static const num _deliveryFee = 15;
  PaymentCardInfo _selectedPaymentCard = const PaymentCardInfo(
    id: 'default-mastercard',
    brand: 'Mastercard',
    last4: '3947',
    cardHolderName: 'Jennyfer Doe',
    expiryDate: '05/23',
    isDefault: true,
  );
  ShippingAddressInfo _selectedShippingAddress = const ShippingAddressInfo(
    id: 'default-address',
    fullName: 'Jane Doe',
    street: '3 Newbridge Court',
    cityLine: 'Chino Hills, CA 91709, United States',
    isDefault: true,
  );

  Future<void> _openShippingAddresses() async {
    final selected = await Navigator.of(context).push<ShippingAddressInfo>(
      MaterialPageRoute(
        builder: (_) => ShippingAddressesPage(
          selectedAddressId: _selectedShippingAddress.id,
        ),
      ),
    );
    if (selected == null || !mounted) return;
    setState(() => _selectedShippingAddress = selected);
  }

  Future<void> _openPaymentMethods() async {
    final selected = await Navigator.of(context).push<PaymentCardInfo>(
      MaterialPageRoute(
        builder: (_) =>
            PaymentMethodsPage(selectedCardId: _selectedPaymentCard.id),
      ),
    );
    if (selected == null || !mounted) return;
    setState(() => _selectedPaymentCard = selected);
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.orderTotal + _deliveryFee;
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _CheckoutTopBar(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 22, 16, 24),
                    children: [
                      const _CheckoutSectionTitle('Shipping address'),
                      const SizedBox(height: 14),
                      _CheckoutAddressCard(
                        address: _selectedShippingAddress,
                        onChange: _openShippingAddresses,
                      ),
                      const SizedBox(height: 44),
                      _CheckoutSectionHeader(
                        title: 'Payment',
                        onChange: _openPaymentMethods,
                      ),
                      const SizedBox(height: 14),
                      _CheckoutPaymentRow(card: _selectedPaymentCard),
                      const SizedBox(height: 44),
                      const _CheckoutSectionTitle('Delivery method'),
                      const SizedBox(height: 18),
                      const _DeliveryMethodsRow(),
                      const SizedBox(height: 42),
                      _CheckoutAmountRow(
                        label: 'Order:',
                        value: ProductData._formatPrice(widget.orderTotal),
                      ),
                      const SizedBox(height: 16),
                      _CheckoutAmountRow(
                        label: 'Delivery:',
                        value: ProductData._formatPrice(_deliveryFee),
                      ),
                      const SizedBox(height: 16),
                      _CheckoutAmountRow(
                        label: 'Summary:',
                        value: ProductData._formatPrice(summary),
                        emphasized: true,
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => const CheckoutSuccessPage(),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.red,
                            foregroundColor: Colors.white,
                            elevation: 4,
                            shadowColor: AppColors.red.withValues(alpha: 0.3),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: const Text(
                            'SUBMIT ORDER',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckoutTopBar extends StatelessWidget {
  const _CheckoutTopBar();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.chevron_left, size: 28),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            ),
          ),
          const Text(
            'Checkout',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class CheckoutSuccessPage extends StatelessWidget {
  const CheckoutSuccessPage({super.key});

  void _continueShopping(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const CategoriesPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFC400),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/images/checkout_success.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                ),
                Positioned(
                  left: 24,
                  right: 24,
                  top: 70,
                  child: Column(
                    children: [
                      const Text(
                        'Success!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 30,
                          height: 1,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Your order will be delivered soon.\nThank you for choosing our app!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 15,
                          height: 1.35,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0,
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        height: 40,
                        child: ElevatedButton(
                          onPressed: () => _continueShopping(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.red,
                            foregroundColor: Colors.white,
                            elevation: 5,
                            shadowColor: AppColors.red.withValues(alpha: 0.32),
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22),
                            ),
                          ),
                          child: const Text(
                            'Continue shopping',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckoutSectionTitle extends StatelessWidget {
  const _CheckoutSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.text,
        fontSize: 16,
        fontWeight: FontWeight.w900,
        letterSpacing: 0,
      ),
    );
  }
}

class _CheckoutSectionHeader extends StatelessWidget {
  const _CheckoutSectionHeader({required this.title, this.onChange});

  final String title;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _CheckoutSectionTitle(title)),
        TextButton(
          onPressed: onChange,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.red,
            minimumSize: const Size(48, 30),
            padding: EdgeInsets.zero,
          ),
          child: const Text(
            'Change',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}

class _CheckoutAddressCard extends StatelessWidget {
  const _CheckoutAddressCard({required this.address, required this.onChange});

  final ShippingAddressInfo address;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 14, 18, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  address.fullName,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  '${address.street}\n${address.cityLine}',
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 14,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onChange,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.red,
              minimumSize: const Size(54, 28),
              padding: EdgeInsets.zero,
            ),
            child: const Text(
              'Change',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckoutPaymentRow extends StatelessWidget {
  const _CheckoutPaymentRow({required this.card});

  final PaymentCardInfo card;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _MastercardBadge(brand: card.brand),
        const SizedBox(width: 18),
        Text(
          '**** **** **** ${card.last4}',
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }
}

class ShippingAddressInfo {
  const ShippingAddressInfo({
    required this.id,
    required this.fullName,
    required this.street,
    required this.cityLine,
    this.city = 'Chino Hills',
    this.state = 'CA',
    this.postalCode = '91709',
    this.country = 'United States',
    this.isDefault = false,
  });

  factory ShippingAddressInfo.fromJson(Map<String, dynamic> json) {
    final street =
        (json['street'] ??
                json['address'] ??
                json['addressLine1'] ??
                json['line1'] ??
                '3 Newbridge Court')
            .toString();
    final city = (json['city'] ?? 'Chino Hills').toString();
    final state = (json['state'] ?? json['province'] ?? 'CA').toString();
    final zip = (json['zip'] ?? json['postalCode'] ?? '91709').toString();
    final country = (json['country'] ?? 'United States').toString();
    final explicitCityLine =
        (json['cityLine'] ?? json['addressLine2'] ?? json['line2'])?.toString();
    return ShippingAddressInfo(
      id: (json['id'] ?? json['addressId'] ?? street).toString(),
      fullName:
          (json['fullName'] ??
                  json['recipientName'] ??
                  json['name'] ??
                  'Jane Doe')
              .toString(),
      street: street,
      cityLine: explicitCityLine?.isNotEmpty == true
          ? explicitCityLine!
          : '$city, $state $zip, $country',
      city: city,
      state: state,
      postalCode: zip,
      country: country,
      isDefault:
          json['isDefault'] as bool? ??
          json['default'] as bool? ??
          json['defaultShippingAddress'] as bool? ??
          false,
    );
  }

  final String id;
  final String fullName;
  final String street;
  final String cityLine;
  final String city;
  final String state;
  final String postalCode;
  final String country;
  final bool isDefault;

  Map<String, dynamic> toJson() {
    return {
      'fullName': fullName,
      'street': street,
      'addressLine1': street,
      'city': city,
      'state': state,
      'postalCode': postalCode,
      'country': country,
      'defaultShippingAddress': isDefault,
    };
  }

  ShippingAddressInfo copyWith({bool? isDefault}) {
    return ShippingAddressInfo(
      id: id,
      fullName: fullName,
      street: street,
      cityLine: cityLine,
      city: city,
      state: state,
      postalCode: postalCode,
      country: country,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  ShippingAddressInfo withFormValues({
    required String fullName,
    required String street,
    required String city,
    required String state,
    required String postalCode,
    required String country,
  }) {
    return ShippingAddressInfo(
      id: id,
      fullName: fullName,
      street: street,
      cityLine: '$city, $state $postalCode, $country',
      city: city,
      state: state,
      postalCode: postalCode,
      country: country,
      isDefault: isDefault,
    );
  }
}

class ShippingAddressesRepository {
  ShippingAddressesRepository._();

  static Future<Map<String, String>> _headers() async {
    final token = await TokenStore.getToken();
    return {
      'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': 'true',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<List<ShippingAddressInfo>> load() async {
    final uris = [
      Uri.parse('${AuthApi.baseUrl}/api/shipping-addresses'),
      Uri.parse('${AuthApi.baseUrl}/api/addresses'),
      Uri.parse('${AuthApi.baseUrl}/api/users/me/addresses'),
      Uri.parse('${AuthApi.baseUrl}/api/users/me/shipping-addresses'),
    ];

    for (final uri in uris) {
      try {
        final response = await http
            .get(uri, headers: await _headers())
            .timeout(const Duration(seconds: 12));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          continue;
        }
        final decoded = jsonDecode(response.body);
        final rawAddresses = decoded is List
            ? decoded
            : decoded is Map<String, dynamic>
            ? decoded['addresses'] ??
                  decoded['shippingAddresses'] ??
                  decoded['data'] ??
                  decoded['content']
            : null;
        if (rawAddresses is List) {
          final addresses = rawAddresses
              .whereType<Map<String, dynamic>>()
              .map(ShippingAddressInfo.fromJson)
              .toList();
          if (addresses.isNotEmpty) return addresses;
        }
      } catch (_) {
        continue;
      }
    }

    return const [
      ShippingAddressInfo(
        id: 'address-1',
        fullName: 'Jane Doe',
        street: '3 Newbridge Court',
        cityLine: 'Chino Hills, CA 91709, United States',
        isDefault: true,
      ),
      ShippingAddressInfo(
        id: 'address-2',
        fullName: 'John Doe',
        street: '3 Newbridge Court',
        cityLine: 'Chino Hills, CA 91709, United States',
      ),
      ShippingAddressInfo(
        id: 'address-3',
        fullName: 'John Doe',
        street: '51 Riverside',
        cityLine: 'Chino Hills, CA 91709, United States',
      ),
    ];
  }

  static Future<ShippingAddressInfo> add(ShippingAddressInfo address) async {
    final uri = Uri.parse('${AuthApi.baseUrl}/api/shipping-addresses');
    final response = await http
        .post(
          uri,
          headers: await _headers(),
          body: jsonEncode(address.toJson()),
        )
        .timeout(const Duration(seconds: 12));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Cannot add shipping address');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) {
      return ShippingAddressInfo.fromJson(decoded);
    }
    return address;
  }

  static Future<ShippingAddressInfo> update(ShippingAddressInfo address) async {
    final uris = [
      Uri.parse('${AuthApi.baseUrl}/api/shipping-addresses/${address.id}'),
      Uri.parse('${AuthApi.baseUrl}/api/addresses/${address.id}'),
      Uri.parse('${AuthApi.baseUrl}/api/users/me/addresses/${address.id}'),
      Uri.parse(
        '${AuthApi.baseUrl}/api/users/me/shipping-addresses/${address.id}',
      ),
    ];

    for (final uri in uris) {
      try {
        final response = await http
            .put(
              uri,
              headers: await _headers(),
              body: jsonEncode(address.toJson()),
            )
            .timeout(const Duration(seconds: 12));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          continue;
        }
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return ShippingAddressInfo.fromJson(decoded);
        }
        return address;
      } catch (_) {
        continue;
      }
    }

    for (final uri in uris) {
      try {
        final response = await http
            .patch(
              uri,
              headers: await _headers(),
              body: jsonEncode(address.toJson()),
            )
            .timeout(const Duration(seconds: 12));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          continue;
        }
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return ShippingAddressInfo.fromJson(decoded);
        }
        return address;
      } catch (_) {
        continue;
      }
    }

    throw Exception('Cannot update shipping address');
  }
}

class ShippingAddressesPage extends StatefulWidget {
  const ShippingAddressesPage({super.key, this.selectedAddressId});

  final String? selectedAddressId;

  @override
  State<ShippingAddressesPage> createState() => _ShippingAddressesPageState();
}

class _ShippingAddressesPageState extends State<ShippingAddressesPage> {
  late Future<List<ShippingAddressInfo>> _addressesLoad;
  List<ShippingAddressInfo> _addresses = const [];
  String? _selectedAddressId;

  @override
  void initState() {
    super.initState();
    _selectedAddressId = widget.selectedAddressId;
    _addressesLoad = ShippingAddressesRepository.load();
  }

  Future<void> _refresh() async {
    final next = ShippingAddressesRepository.load();
    setState(() => _addressesLoad = next);
    final addresses = await next;
    if (mounted) setState(() => _addresses = addresses);
  }

  void _selectAddress(ShippingAddressInfo address) {
    setState(() => _selectedAddressId = address.id);
    Navigator.of(context).pop(address);
  }

  Future<void> _openAddAddressPage() async {
    final address = await Navigator.of(context).push<ShippingAddressInfo>(
      MaterialPageRoute(builder: (_) => const AddShippingAddressPage()),
    );
    if (address == null || !mounted) return;
    ShippingAddressInfo savedAddress;
    try {
      savedAddress = await ShippingAddressesRepository.add(address);
    } catch (_) {
      savedAddress = address;
    }
    final currentAddresses = savedAddress.isDefault
        ? _addresses
              .map((address) => address.copyWith(isDefault: false))
              .toList()
        : _addresses;
    final nextAddresses = [...currentAddresses, savedAddress];
    if (!mounted) return;
    setState(() {
      _addresses = nextAddresses;
      _addressesLoad = Future.value(nextAddresses);
      _selectedAddressId = savedAddress.id;
    });
    Navigator.of(context).pop(savedAddress);
  }

  Future<void> _openEditAddressPage(ShippingAddressInfo address) async {
    final editedAddress = await Navigator.of(context).push<ShippingAddressInfo>(
      MaterialPageRoute(
        builder: (_) => AddShippingAddressPage(initialAddress: address),
      ),
    );
    if (editedAddress == null || !mounted) return;

    ShippingAddressInfo savedAddress;
    try {
      savedAddress = await ShippingAddressesRepository.update(editedAddress);
    } catch (_) {
      savedAddress = editedAddress;
    }

    final nextAddresses = _addresses
        .map((item) => item.id == savedAddress.id ? savedAddress : item)
        .toList();
    setState(() {
      _addresses = nextAddresses;
      _addressesLoad = Future.value(nextAddresses);
      if (_selectedAddressId == address.id || savedAddress.isDefault) {
        _selectedAddressId = savedAddress.id;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _ShippingAddressesTopBar(),
                    Expanded(
                      child: FutureBuilder<List<ShippingAddressInfo>>(
                        future: _addressesLoad,
                        builder: (context, snapshot) {
                          final addresses = snapshot.data ?? _addresses;
                          if (snapshot.hasData &&
                              !listEquals(_addresses, addresses)) {
                            _addresses = addresses;
                          }
                          final selectedId =
                              _selectedAddressId ??
                              (addresses
                                      .where((address) => address.isDefault)
                                      .firstOrNull
                                      ?.id ??
                                  (addresses.isNotEmpty
                                      ? addresses.first.id
                                      : null));
                          return RefreshIndicator(
                            onRefresh: _refresh,
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                26,
                                16,
                                104,
                              ),
                              children: [
                                if (addresses.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 80),
                                    child: Center(
                                      child: Text(
                                        'No shipping addresses found.',
                                        style: TextStyle(
                                          color: Color(0xFF9B9B9B),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  for (final address in addresses) ...[
                                    _ShippingAddressCard(
                                      address: address,
                                      selected: address.id == selectedId,
                                      onSelected: () => _selectAddress(address),
                                      onEdit: () =>
                                          _openEditAddressPage(address),
                                    ),
                                    const SizedBox(height: 24),
                                  ],
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                Positioned(
                  right: 16,
                  bottom: 34,
                  child: FloatingActionButton.small(
                    onPressed: _openAddAddressPage,
                    backgroundColor: AppColors.text,
                    foregroundColor: Colors.white,
                    elevation: 5,
                    child: const Icon(Icons.add, size: 26),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShippingAddressesTopBar extends StatelessWidget {
  const _ShippingAddressesTopBar();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.chevron_left, size: 28),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            ),
          ),
          const Text(
            'Shipping Addresses',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _ShippingAddressCard extends StatelessWidget {
  const _ShippingAddressCard({
    required this.address,
    required this.selected,
    required this.onSelected,
    required this.onEdit,
  });

  final ShippingAddressInfo address;
  final bool selected;
  final VoidCallback onSelected;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 16, 18, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  address.fullName,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
                  ),
                ),
              ),
              TextButton(
                onPressed: onEdit,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.red,
                  minimumSize: const Size(40, 24),
                  padding: EdgeInsets.zero,
                ),
                child: const Text(
                  'Edit',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${address.street}\n${address.cityLine}',
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 14,
              height: 1.45,
              fontWeight: FontWeight.w500,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 10),
          InkWell(
            onTap: onSelected,
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: Checkbox(
                    value: selected,
                    onChanged: (_) => onSelected(),
                    activeColor: AppColors.text,
                    checkColor: Colors.white,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Use as the shipping address',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AddShippingAddressPage extends StatefulWidget {
  const AddShippingAddressPage({super.key, this.initialAddress});

  final ShippingAddressInfo? initialAddress;

  @override
  State<AddShippingAddressPage> createState() => _AddShippingAddressPageState();
}

class _AddShippingAddressPageState extends State<AddShippingAddressPage> {
  late final TextEditingController _fullName;
  late final TextEditingController _address;
  late final TextEditingController _city;
  late final TextEditingController _state;
  late final TextEditingController _zip;
  late final TextEditingController _country;

  @override
  void initState() {
    super.initState();
    final initialAddress = widget.initialAddress;
    _fullName = TextEditingController(text: initialAddress?.fullName ?? '');
    _address = TextEditingController(
      text: initialAddress?.street ?? '3 Newbridge Court',
    );
    _city = TextEditingController(text: initialAddress?.city ?? 'Chino Hills');
    _state = TextEditingController(text: initialAddress?.state ?? 'California');
    _zip = TextEditingController(text: initialAddress?.postalCode ?? '91709');
    _country = TextEditingController(
      text: initialAddress?.country ?? 'United States',
    );
  }

  @override
  void dispose() {
    _fullName.dispose();
    _address.dispose();
    _city.dispose();
    _state.dispose();
    _zip.dispose();
    _country.dispose();
    super.dispose();
  }

  void _save() {
    final fullName = _fullName.text.trim().isEmpty
        ? 'Jane Doe'
        : _fullName.text.trim();
    final city = _city.text.trim().isEmpty ? 'Chino Hills' : _city.text.trim();
    final state = _state.text.trim().isEmpty
        ? 'California'
        : _state.text.trim();
    final zip = _zip.text.trim().isEmpty ? '91709' : _zip.text.trim();
    final country = _country.text.trim().isEmpty
        ? 'United States'
        : _country.text.trim();
    Navigator.of(context).pop(
      (widget.initialAddress ??
              ShippingAddressInfo(
                id: 'local-address-${DateTime.now().millisecondsSinceEpoch}',
                fullName: fullName,
                street: _address.text.trim().isEmpty
                    ? '3 Newbridge Court'
                    : _address.text.trim(),
                cityLine: '$city, $state $zip, $country',
                isDefault: true,
              ))
          .withFormValues(
            fullName: fullName,
            street: _address.text.trim().isEmpty
                ? '3 Newbridge Court'
                : _address.text.trim(),
            city: city,
            state: state,
            postalCode: zip,
            country: country,
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _AddShippingAddressTopBar(
                  title: widget.initialAddress == null
                      ? 'Adding Shipping Address'
                      : 'Editing Shipping Address',
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 28, 16, 24),
                    children: [
                      _ShippingAddressInput(
                        controller: _fullName,
                        label: 'Full name',
                        keyboardType: TextInputType.name,
                      ),
                      const SizedBox(height: 18),
                      _ShippingAddressInput(
                        controller: _address,
                        label: 'Address',
                        keyboardType: TextInputType.streetAddress,
                      ),
                      const SizedBox(height: 18),
                      _ShippingAddressInput(
                        controller: _city,
                        label: 'City',
                        keyboardType: TextInputType.text,
                      ),
                      const SizedBox(height: 18),
                      _ShippingAddressInput(
                        controller: _state,
                        label: 'State/Province/Region',
                        keyboardType: TextInputType.text,
                      ),
                      const SizedBox(height: 18),
                      _ShippingAddressInput(
                        controller: _zip,
                        label: 'Zip Code (Postal Code)',
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 18),
                      _ShippingAddressInput(
                        controller: _country,
                        label: 'Country',
                        keyboardType: TextInputType.text,
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: AppColors.text,
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: 42),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _save,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.red,
                            foregroundColor: Colors.white,
                            elevation: 4,
                            shadowColor: AppColors.red.withValues(alpha: 0.3),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: const Text(
                            'SAVE ADDRESS',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddShippingAddressTopBar extends StatelessWidget {
  const _AddShippingAddressTopBar({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.chevron_left, size: 28),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            ),
          ),
          Text(
            title,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _ShippingAddressInput extends StatelessWidget {
  const _ShippingAddressInput({
    required this.controller,
    required this.label,
    required this.keyboardType,
    this.trailing,
  });

  final TextEditingController controller;
  final String label;
  final TextInputType keyboardType;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 66,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              decoration: InputDecoration(
                labelText: label,
                border: InputBorder.none,
                floatingLabelBehavior: FloatingLabelBehavior.auto,
                labelStyle: const TextStyle(
                  color: Color(0xFF9B9B9B),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0,
                ),
              ),
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 14,
                fontWeight: FontWeight.w500,
                letterSpacing: 0,
              ),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 10), trailing!],
        ],
      ),
    );
  }
}

class _MastercardBadge extends StatelessWidget {
  const _MastercardBadge({this.brand = 'Mastercard'});

  final String brand;

  @override
  Widget build(BuildContext context) {
    final isVisa = brand.toLowerCase().contains('visa');
    return Container(
      width: 70,
      height: 38,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isVisa)
            const Text(
              'VISA',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 15,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
              ),
            )
          else ...[
            Positioned(
              left: 21,
              child: Container(
                width: 18,
                height: 18,
                decoration: const BoxDecoration(
                  color: Color(0xFFFF5F00),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              left: 31,
              child: Container(
                width: 18,
                height: 18,
                decoration: const BoxDecoration(
                  color: Color(0xFFF79E1B),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DeliveryMethodsRow extends StatelessWidget {
  const _DeliveryMethodsRow();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(
          child: _DeliveryMethodCard(label: 'FedEx', color: Color(0xFF4D148C)),
        ),
        SizedBox(width: 18),
        Expanded(
          child: _DeliveryMethodCard(
            label: 'USPS.COM',
            color: Color(0xFF333366),
          ),
        ),
        SizedBox(width: 18),
        Expanded(
          child: _DeliveryMethodCard(label: 'DHL', color: Color(0xFFD40511)),
        ),
      ],
    );
  }
}

class _DeliveryMethodCard extends StatelessWidget {
  const _DeliveryMethodCard({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              fontStyle: label == 'DHL' ? FontStyle.italic : FontStyle.normal,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            '2-3 days',
            style: TextStyle(
              color: Color(0xFF9B9B9B),
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckoutAmountRow extends StatelessWidget {
  const _CheckoutAmountRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            color: emphasized
                ? const Color(0xFF9B9B9B)
                : const Color(0xFF9B9B9B),
            fontSize: emphasized ? 16 : 14,
            fontWeight: emphasized ? FontWeight.w900 : FontWeight.w500,
            letterSpacing: 0,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            color: AppColors.text,
            fontSize: emphasized ? 18 : 16,
            fontWeight: FontWeight.w900,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }
}

class PaymentCardInfo {
  const PaymentCardInfo({
    required this.id,
    required this.brand,
    required this.last4,
    required this.cardHolderName,
    required this.expiryDate,
    this.isDefault = false,
  });

  factory PaymentCardInfo.fromJson(Map<String, dynamic> json) {
    final number = (json['cardNumber'] ?? json['number'])?.toString() ?? '';
    final last4 =
        (json['last4'] ??
                json['lastFour'] ??
                json['lastDigits'] ??
                (number.length >= 4 ? number.substring(number.length - 4) : ''))
            .toString();
    final month = (json['expiryMonth'] ?? json['expMonth'])?.toString();
    final year = (json['expiryYear'] ?? json['expYear'])?.toString();
    final expiry = (json['expiryDate'] ?? json['expirationDate'])?.toString();
    return PaymentCardInfo(
      id: (json['id'] ?? json['cardId'] ?? last4).toString(),
      brand: (json['brand'] ?? json['cardType'] ?? json['type'] ?? 'Mastercard')
          .toString(),
      last4: last4.isEmpty ? '3947' : last4,
      cardHolderName:
          (json['cardHolderName'] ??
                  json['holderName'] ??
                  json['nameOnCard'] ??
                  'Jennyfer Doe')
              .toString(),
      expiryDate: expiry?.isNotEmpty == true
          ? expiry!
          : '${month ?? '05'}/${year ?? '23'}',
      isDefault:
          json['isDefault'] as bool? ??
          json['default'] as bool? ??
          json['defaultPaymentMethod'] as bool? ??
          false,
    );
  }

  final String id;
  final String brand;
  final String last4;
  final String cardHolderName;
  final String expiryDate;
  final bool isDefault;

  Map<String, dynamic> toJson() {
    return {
      'brand': brand,
      'last4': last4,
      'cardHolderName': cardHolderName,
      'expiryDate': expiryDate,
      'defaultPaymentMethod': isDefault,
    };
  }

  PaymentCardInfo copyWith({bool? isDefault}) {
    return PaymentCardInfo(
      id: id,
      brand: brand,
      last4: last4,
      cardHolderName: cardHolderName,
      expiryDate: expiryDate,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}

class PaymentMethodsRepository {
  PaymentMethodsRepository._();

  static Future<Map<String, String>> _headers() async {
    final token = await TokenStore.getToken();
    return {
      'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': 'true',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<List<PaymentCardInfo>> load() async {
    final uris = [
      Uri.parse('${AuthApi.baseUrl}/api/payment-methods'),
      Uri.parse('${AuthApi.baseUrl}/api/payments/cards'),
      Uri.parse('${AuthApi.baseUrl}/api/cards'),
      Uri.parse('${AuthApi.baseUrl}/api/users/me/payment-methods'),
    ];

    for (final uri in uris) {
      try {
        final response = await http
            .get(uri, headers: await _headers())
            .timeout(const Duration(seconds: 12));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          continue;
        }
        final decoded = jsonDecode(response.body);
        final rawCards = decoded is List
            ? decoded
            : decoded is Map<String, dynamic>
            ? decoded['cards'] ??
                  decoded['paymentMethods'] ??
                  decoded['methods'] ??
                  decoded['data'] ??
                  decoded['content']
            : null;
        if (rawCards is List) {
          final cards = rawCards
              .whereType<Map<String, dynamic>>()
              .map(PaymentCardInfo.fromJson)
              .toList();
          if (cards.isNotEmpty) return cards;
        }
      } catch (_) {
        continue;
      }
    }

    return const [
      PaymentCardInfo(
        id: 'default-mastercard',
        brand: 'Mastercard',
        last4: '3947',
        cardHolderName: 'Jennyfer Doe',
        expiryDate: '05/23',
        isDefault: true,
      ),
      PaymentCardInfo(
        id: 'default-visa',
        brand: 'Visa',
        last4: '4546',
        cardHolderName: 'Jennyfer Doe',
        expiryDate: '11/22',
      ),
    ];
  }

  static Future<PaymentCardInfo> add(PaymentCardInfo card) async {
    final uri = Uri.parse('${AuthApi.baseUrl}/api/payment-methods');
    final response = await http
        .post(uri, headers: await _headers(), body: jsonEncode(card.toJson()))
        .timeout(const Duration(seconds: 12));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Cannot add payment card');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) {
      return PaymentCardInfo.fromJson(decoded);
    }
    return card;
  }
}

class PaymentMethodsPage extends StatefulWidget {
  const PaymentMethodsPage({super.key, this.selectedCardId});

  final String? selectedCardId;

  @override
  State<PaymentMethodsPage> createState() => _PaymentMethodsPageState();
}

class _PaymentMethodsPageState extends State<PaymentMethodsPage> {
  late Future<List<PaymentCardInfo>> _cardsLoad;
  List<PaymentCardInfo> _cards = const [];
  String? _selectedCardId;

  @override
  void initState() {
    super.initState();
    _selectedCardId = widget.selectedCardId;
    _cardsLoad = PaymentMethodsRepository.load();
  }

  Future<void> _refresh() async {
    final next = PaymentMethodsRepository.load();
    setState(() => _cardsLoad = next);
    final cards = await next;
    if (mounted) setState(() => _cards = cards);
  }

  void _selectCard(PaymentCardInfo card) {
    setState(() => _selectedCardId = card.id);
    Navigator.of(context).pop(card);
  }

  Future<void> _showAddCardSheet() async {
    final card = await showModalBottomSheet<PaymentCardInfo>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AddNewCardSheet(),
    );
    if (card == null || !mounted) return;
    PaymentCardInfo savedCard;
    try {
      savedCard = await PaymentMethodsRepository.add(card);
    } catch (_) {
      savedCard = card;
    }
    final currentCards = savedCard.isDefault
        ? _cards.map((card) => card.copyWith(isDefault: false)).toList()
        : _cards;
    final nextCards = [...currentCards, savedCard];
    if (!mounted) return;
    setState(() {
      _cards = nextCards;
      _cardsLoad = Future.value(nextCards);
      if (savedCard.isDefault) _selectedCardId = savedCard.id;
    });
    if (savedCard.isDefault) {
      Navigator.of(context).pop(savedCard);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _PaymentMethodsTopBar(),
                    Expanded(
                      child: FutureBuilder<List<PaymentCardInfo>>(
                        future: _cardsLoad,
                        builder: (context, snapshot) {
                          final cards = snapshot.data ?? _cards;
                          if (snapshot.hasData && !listEquals(_cards, cards)) {
                            _cards = cards;
                          }
                          final defaultId =
                              _selectedCardId ??
                              (cards
                                      .where((card) => card.isDefault)
                                      .firstOrNull
                                      ?.id ??
                                  (cards.isNotEmpty ? cards.first.id : null));
                          return RefreshIndicator(
                            onRefresh: _refresh,
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                22,
                                16,
                                104,
                              ),
                              children: [
                                const Text(
                                  'Your payment cards',
                                  style: TextStyle(
                                    color: AppColors.text,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                if (cards.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 80),
                                    child: Center(
                                      child: Text(
                                        'No payment cards found.',
                                        style: TextStyle(
                                          color: Color(0xFF9B9B9B),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  for (final card in cards) ...[
                                    _PaymentMethodCard(
                                      card: card,
                                      selected: card.id == defaultId,
                                      onSelected: () => _selectCard(card),
                                    ),
                                    const SizedBox(height: 32),
                                  ],
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                Positioned(
                  right: 16,
                  bottom: 34,
                  child: FloatingActionButton.small(
                    onPressed: _showAddCardSheet,
                    backgroundColor: AppColors.text,
                    foregroundColor: Colors.white,
                    elevation: 5,
                    child: const Icon(Icons.add, size: 26),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PaymentMethodsTopBar extends StatelessWidget {
  const _PaymentMethodsTopBar();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.chevron_left, size: 28),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            ),
          ),
          const Text(
            'Payment methods',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentMethodCard extends StatelessWidget {
  const _PaymentMethodCard({
    required this.card,
    required this.selected,
    required this.onSelected,
  });

  final PaymentCardInfo card;
  final bool selected;
  final VoidCallback onSelected;

  bool get _isVisa => card.brand.toLowerCase().contains('visa');

  @override
  Widget build(BuildContext context) {
    final background = _isVisa ? const Color(0xFFA6A6A6) : AppColors.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 224,
          padding: const EdgeInsets.fromLTRB(26, 28, 26, 22),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(6),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1F000000),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                right: -42,
                top: -72,
                child: Container(
                  width: 210,
                  height: 210,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(
                      alpha: _isVisa ? 0.04 : 0.12,
                    ),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                left: -80,
                bottom: -96,
                child: Container(
                  width: 260,
                  height: 180,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(
                      alpha: _isVisa ? 0.04 : 0.10,
                    ),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                child: _CardChip(
                  color: _isVisa
                      ? const Color(0xFFFFB13B)
                      : const Color(0xFFF6B24A),
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                child: Text(
                  _isVisa ? 'VISA' : '',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    letterSpacing: 0,
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 72,
                child: Text(
                  '* * * *  * * * *  * * * *  ${card.last4}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              Positioned(
                left: 0,
                bottom: 0,
                child: _CardField(
                  label: 'Card Holder Name',
                  value: card.cardHolderName,
                ),
              ),
              Positioned(
                left: 156,
                bottom: 0,
                child: _CardField(label: 'Expiry Date', value: card.expiryDate),
              ),
              if (!_isVisa)
                const Positioned(
                  right: 0,
                  bottom: 0,
                  child: _MiniMastercardMark(),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        InkWell(
          onTap: onSelected,
          child: Row(
            children: [
              SizedBox(
                width: 22,
                height: 22,
                child: Checkbox(
                  value: selected,
                  onChanged: (_) => onSelected(),
                  activeColor: AppColors.text,
                  checkColor: Colors.white,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Use as default payment method',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AddNewCardSheet extends StatefulWidget {
  const _AddNewCardSheet();

  @override
  State<_AddNewCardSheet> createState() => _AddNewCardSheetState();
}

class _AddNewCardSheetState extends State<_AddNewCardSheet> {
  final _name = TextEditingController();
  final _number = TextEditingController(text: '5546 8205 3693 3947');
  final _expiry = TextEditingController(text: '05/23');
  final _cvv = TextEditingController(text: '567');
  bool _defaultPayment = true;

  @override
  void dispose() {
    _name.dispose();
    _number.dispose();
    _expiry.dispose();
    _cvv.dispose();
    super.dispose();
  }

  String get _last4 {
    final digits = _number.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 4) return '0000';
    return digits.substring(digits.length - 4);
  }

  String get _brand {
    final digits = _number.text.replaceAll(RegExp(r'\D'), '');
    return digits.startsWith('4') ? 'Visa' : 'Mastercard';
  }

  void _submit() {
    final holder = _name.text.trim().isEmpty
        ? 'Jennyfer Doe'
        : _name.text.trim();
    Navigator.of(context).pop(
      PaymentCardInfo(
        id: 'local-${DateTime.now().millisecondsSinceEpoch}',
        brand: _brand,
        last4: _last4,
        cardHolderName: holder,
        expiryDate: _expiry.text.trim().isEmpty ? '05/23' : _expiry.text.trim(),
        isDefault: _defaultPayment,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: Material(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            clipBehavior: Clip.antiAlias,
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 60,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFC4C4C4),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    const Center(
                      child: Text(
                        'Add new card',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    _AddCardTextField(
                      controller: _name,
                      hint: 'Name on card',
                      keyboardType: TextInputType.name,
                    ),
                    const SizedBox(height: 16),
                    _AddCardTextField(
                      controller: _number,
                      hint: 'Card number',
                      keyboardType: TextInputType.number,
                      trailing: const _MiniMastercardMark(),
                    ),
                    const SizedBox(height: 16),
                    _AddCardTextField(
                      controller: _expiry,
                      hint: 'Expire Date',
                      keyboardType: TextInputType.datetime,
                    ),
                    const SizedBox(height: 16),
                    _AddCardTextField(
                      controller: _cvv,
                      hint: 'CVV',
                      keyboardType: TextInputType.number,
                      trailing: const Icon(
                        Icons.help_outline,
                        color: Color(0xFFC4C4C4),
                        size: 22,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        SizedBox(
                          width: 22,
                          height: 22,
                          child: Checkbox(
                            value: _defaultPayment,
                            onChanged: (value) => setState(
                              () => _defaultPayment = value ?? false,
                            ),
                            activeColor: AppColors.text,
                            checkColor: Colors.white,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Set as default payment method',
                            style: TextStyle(
                              color: AppColors.text,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.red,
                          foregroundColor: Colors.white,
                          elevation: 4,
                          shadowColor: AppColors.red.withValues(alpha: 0.3),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        child: const Text(
                          'ADD CARD',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddCardTextField extends StatelessWidget {
  const _AddCardTextField({
    required this.controller,
    required this.hint,
    required this.keyboardType,
    this.trailing,
  });

  final TextEditingController controller;
  final String hint;
  final TextInputType keyboardType;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0xFFEAEAEA)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              decoration: InputDecoration(
                hintText: hint,
                border: InputBorder.none,
                hintStyle: const TextStyle(
                  color: Color(0xFF9B9B9B),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 14,
                fontWeight: FontWeight.w500,
                letterSpacing: 0,
              ),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 10), trailing!],
        ],
      ),
    );
  }
}

class _CardChip extends StatelessWidget {
  const _CardChip({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 26,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(7),
      ),
      child: CustomPaint(painter: _CardChipPainter()),
    );
  }
}

class _CardChipPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x33000000)
      ..strokeWidth = 0.8;
    canvas.drawLine(
      Offset(0, size.height * 0.38),
      Offset(size.width, size.height * 0.38),
      paint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.62),
      Offset(size.width, size.height * 0.62),
      paint,
    );
    canvas.drawLine(
      Offset(size.width * 0.34, 0),
      Offset(size.width * 0.34, size.height),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CardField extends StatelessWidget {
  const _CardField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9,
            fontWeight: FontWeight.w500,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w900,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }
}

class _MiniMastercardMark extends StatelessWidget {
  const _MiniMastercardMark();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      height: 24,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 5,
            child: Container(
              width: 17,
              height: 17,
              decoration: const BoxDecoration(
                color: Color(0xFFEB001B),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 5,
            child: Container(
              width: 17,
              height: 17,
              decoration: const BoxDecoration(
                color: Color(0xFFF79E1B),
                shape: BoxShape.circle,
              ),
            ),
          ),
          const Positioned(
            bottom: 0,
            child: Text(
              'mastercard',
              style: TextStyle(
                color: Colors.white,
                fontSize: 5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BagProductCard extends StatefulWidget {
  const _BagProductCard({required this.item, required this.onChanged});

  final BagItem item;
  final Future<void> Function() onChanged;

  @override
  State<_BagProductCard> createState() => _BagProductCardState();
}

class _BagProductCardState extends State<_BagProductCard> {
  late int _quantity;

  @override
  void initState() {
    super.initState();
    _quantity = widget.item.quantity;
  }

  void _changeQuantity(int delta) {
    setState(() => _quantity = (_quantity + delta).clamp(1, 99).toInt());
  }

  Future<void> _addToFavorites() async {
    try {
      await FavoritesRepository.add(
        FavoriteItem(
          product: widget.item.product,
          size: widget.item.size,
          color: widget.item.color,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã thêm vào mục yêu thích')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot add favorite right now.')),
      );
    }
  }

  Future<void> _deleteFromBag() async {
    final removeRequest = BagRepository.remove(widget.item);
    await widget.onChanged();
    await removeRequest;
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Đã xóa khỏi giỏ hàng')));
  }

  Future<void> _handleMenuAction(String action) async {
    if (action == 'favorite') {
      await _addToFavorites();
    } else if (action == 'delete') {
      await _deleteFromBag();
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item.product;
    final total = widget.item.unitPrice * _quantity;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shadowColor: const Color(0x19000000),
      child: SizedBox(
        height: 112,
        child: Row(
          children: [
            SizedBox(
              width: 112,
              height: 112,
              child: _ProductImage(
                image: item.image,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 10, 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: _handleMenuAction,
                          padding: EdgeInsets.zero,
                          position: PopupMenuPosition.under,
                          color: Colors.white,
                          elevation: 8,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'favorite',
                              height: 44,
                              child: Center(
                                child: Text(
                                  'Add to favorites',
                                  style: TextStyle(
                                    color: AppColors.text,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 0,
                                  ),
                                ),
                              ),
                            ),
                            PopupMenuDivider(height: 1),
                            PopupMenuItem(
                              value: 'delete',
                              height: 44,
                              child: Center(
                                child: Text(
                                  'Delete from the list',
                                  style: TextStyle(
                                    color: AppColors.text,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 0,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          child: const SizedBox(
                            width: 28,
                            height: 28,
                            child: Icon(
                              Icons.more_vert,
                              color: Color(0xFFBDBDBD),
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          'Color: ${widget.item.color}',
                          style: const TextStyle(
                            color: Color(0xFF9B9B9B),
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 18),
                        Text(
                          'Size: ${widget.item.size}',
                          style: const TextStyle(
                            color: Color(0xFF9B9B9B),
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        _QuantityButton(
                          icon: Icons.remove,
                          onTap: () => _changeQuantity(-1),
                        ),
                        SizedBox(
                          width: 34,
                          child: Text(
                            '$_quantity',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        _QuantityButton(
                          icon: Icons.add,
                          onTap: () => _changeQuantity(1),
                        ),
                        const Spacer(),
                        Text(
                          ProductData._formatPrice(total),
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuantityButton extends StatelessWidget {
  const _QuantityButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 36,
        height: 36,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: const Color(0xFF9B9B9B), size: 18),
      ),
    );
  }
}

class _PromoCodeField extends StatelessWidget {
  const _PromoCodeField({
    required this.code,
    required this.onPressed,
    required this.onClear,
  });

  final String code;
  final VoidCallback onPressed;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                code.isEmpty ? 'Enter your promo code' : code,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: code.isEmpty
                      ? const Color(0xFFB8B8B8)
                      : AppColors.text,
                  fontSize: 12,
                  fontWeight: code.isEmpty ? FontWeight.w500 : FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: code.isEmpty ? onPressed : onClear,
            borderRadius: BorderRadius.circular(21),
            child: SizedBox(
              width: 42,
              height: 42,
              child: code.isEmpty
                  ? Container(
                      decoration: const BoxDecoration(
                        color: AppColors.text,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_forward,
                        color: Colors.white,
                        size: 18,
                      ),
                    )
                  : const Icon(Icons.close, color: Color(0xFF9B9B9B), size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class PromoCode {
  const PromoCode({
    required this.code,
    required this.title,
    required this.discountPercent,
    required this.daysRemaining,
    this.imageUrl = '',
  });

  factory PromoCode.fromJson(Map<String, dynamic> json) {
    final expiresAt =
        json['expiresAt'] ?? json['expirationDate'] ?? json['validUntil'];
    return PromoCode(
      code:
          (json['code'] ?? json['promoCode'] ?? json['couponCode'])
              ?.toString() ??
          '',
      title:
          (json['title'] ?? json['name'] ?? json['description'])?.toString() ??
          'Personal offer',
      discountPercent:
          ProductData._priceAsNumber(
            json['discountPercent'] ?? json['discount'] ?? json['percent'],
          )?.round() ??
          0,
      daysRemaining:
          ProductData._priceAsNumber(json['daysRemaining'])?.round() ??
          _daysUntil(expiresAt),
      imageUrl:
          (json['imageUrl'] ?? json['image'] ?? json['photoUrl'])?.toString() ??
          '',
    );
  }

  final String code;
  final String title;
  final int discountPercent;
  final int daysRemaining;
  final String imageUrl;

  static int _daysUntil(Object? value) {
    if (value is! String) return 0;
    final date = DateTime.tryParse(value);
    if (date == null) return 0;
    return date.difference(DateTime.now()).inDays.clamp(0, 999).toInt();
  }
}

class PromoCodesRepository {
  PromoCodesRepository._();

  static Future<List<PromoCode>> load() async {
    final token = await TokenStore.getToken();
    final headers = {
      'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': 'true',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    final endpoints = [
      Uri.parse('${AuthApi.baseUrl}/api/promocodes'),
      Uri.parse('${AuthApi.baseUrl}/api/promo-codes'),
      Uri.parse('${AuthApi.baseUrl}/api/promocodes/available'),
      Uri.parse('${AuthApi.baseUrl}/api/coupons'),
    ];

    for (final uri in endpoints) {
      try {
        final response = await http
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 12));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          continue;
        }
        final decoded = jsonDecode(response.body);
        final rawCodes = decoded is List
            ? decoded
            : decoded is Map<String, dynamic>
            ? decoded['promocodes'] ??
                  decoded['promoCodes'] ??
                  decoded['coupons'] ??
                  decoded['data'] ??
                  decoded['content']
            : null;
        if (rawCodes is! List) continue;
        return rawCodes
            .whereType<Map<String, dynamic>>()
            .map(PromoCode.fromJson)
            .where((promo) => promo.code.isNotEmpty)
            .toList();
      } catch (_) {
        continue;
      }
    }
    return const [];
  }
}

class _PromoCodesSheet extends StatefulWidget {
  const _PromoCodesSheet();

  @override
  State<_PromoCodesSheet> createState() => _PromoCodesSheetState();
}

class _PromoCodesSheetState extends State<_PromoCodesSheet> {
  late Future<List<PromoCode>> _promoCodesLoad;

  @override
  void initState() {
    super.initState();
    _promoCodesLoad = PromoCodesRepository.load();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.58,
      minChildSize: 0.42,
      maxChildSize: 0.9,
      builder: (context, controller) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFFF8F8F8),
            borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFF9B9B9B),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _PromoCodeEntryField(
                    onSubmit: (code) => Navigator.of(context).pop(code),
                  ),
                ),
                const SizedBox(height: 22),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Your Promo Codes',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: FutureBuilder<List<PromoCode>>(
                    future: _promoCodesLoad,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final promos = snapshot.data ?? const <PromoCode>[];
                      if (promos.isEmpty) {
                        return ListView(
                          controller: controller,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 36, 16, 24),
                          children: const [
                            Center(
                              child: Text(
                                'No promo codes available.',
                                style: TextStyle(
                                  color: Color(0xFF9B9B9B),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        );
                      }
                      return ListView.separated(
                        controller: controller,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount: promos.length,
                        separatorBuilder: (_, index) =>
                            const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          return _PromoCodeCard(promo: promos[index]);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PromoCodeEntryField extends StatefulWidget {
  const _PromoCodeEntryField({required this.onSubmit});

  final ValueChanged<String> onSubmit;

  @override
  State<_PromoCodeEntryField> createState() => _PromoCodeEntryFieldState();
}

class _PromoCodeEntryFieldState extends State<_PromoCodeEntryField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final code = _controller.text.trim();
    if (code.isNotEmpty) widget.onSubmit(code);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: const InputDecoration(
                hintText: 'Enter your promo code',
                hintStyle: TextStyle(
                  color: Color(0xFFB8B8B8),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 14),
              ),
            ),
          ),
          InkWell(
            onTap: _submit,
            borderRadius: BorderRadius.circular(21),
            child: Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: AppColors.text,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_forward,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PromoCodeCard extends StatelessWidget {
  const _PromoCodeCard({required this.promo});

  final PromoCode promo;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shadowColor: const Color(0x0F000000),
      child: SizedBox(
        height: 80,
        child: Stack(
          children: [
            Row(
              children: [
                _PromoDiscountBlock(promo: promo),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 96, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                promo.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.text,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          promo.code,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              top: 11,
              right: 12,
              child: Text(
                '${promo.daysRemaining} days remaining',
                style: const TextStyle(
                  color: Color(0xFFB8B8B8),
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0,
                ),
              ),
            ),
            Positioned(
              right: 12,
              top: 39,
              child: SizedBox(
                width: 78,
                height: 30,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(promo.code),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.red,
                    foregroundColor: Colors.white,
                    elevation: 4,
                    shadowColor: AppColors.red.withValues(alpha: 0.3),
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Text(
                    'Apply',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PromoDiscountBlock extends StatelessWidget {
  const _PromoDiscountBlock({required this.promo});

  final PromoCode promo;

  @override
  Widget build(BuildContext context) {
    final child = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '${promo.discountPercent}',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            height: 0.95,
            fontWeight: FontWeight.w900,
            letterSpacing: 0,
          ),
        ),
        const Text(
          '% off',
          style: TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
          ),
        ),
      ],
    );

    if (promo.imageUrl.isNotEmpty) {
      return SizedBox(
        width: 80,
        height: 80,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _ProductImage(
              image: promo.imageUrl,
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
            Container(color: Colors.black.withValues(alpha: 0.3)),
            child,
          ],
        ),
      );
    }

    return Container(
      width: 80,
      height: 80,
      color: promo.discountPercent >= 20
          ? AppColors.text
          : promo.discountPercent >= 15
          ? const Color(0xFFDDBB7A)
          : AppColors.red,
      child: child,
    );
  }
}

class _BagTotalRow extends StatelessWidget {
  const _BagTotalRow({required this.total});

  final num total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text(
          'Total amount:',
          style: TextStyle(
            color: Color(0xFF9B9B9B),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const Spacer(),
        Text(
          ProductData._formatPrice(total),
          style: const TextStyle(
            color: AppColors.text,
            fontSize: 18,
            fontWeight: FontWeight.w900,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }
}

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  late Future<List<FavoriteItem>> _favoritesLoad;
  bool _gridMode = false;
  _SortMode _sortMode = _SortMode.none;

  @override
  void initState() {
    super.initState();
    _favoritesLoad = FavoritesRepository.load();
  }

  Future<void> _refresh() async {
    final next = FavoritesRepository.load();
    setState(() => _favoritesLoad = next);
    await next;
  }

  Future<void> _removeFavorite(FavoriteItem favorite) async {
    final removeRequest = FavoritesRepository.remove(favorite);
    if (!mounted) return;
    setState(() {
      _favoritesLoad = Future.value(FavoritesRepository.localItems);
    });
    await removeRequest;
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Removed from favorites.')));
  }

  List<FavoriteItem> _sortedFavorites(List<FavoriteItem> favorites) {
    final sorted = [...favorites];
    if (_sortMode == _SortMode.priceLowToHigh) {
      sorted.sort(
        (a, b) => _WomenTopsPageState._priceValue(
          a.product.price,
        ).compareTo(_WomenTopsPageState._priceValue(b.product.price)),
      );
    } else if (_sortMode == _SortMode.priceHighToLow) {
      sorted.sort(
        (a, b) => _WomenTopsPageState._priceValue(
          b.product.price,
        ).compareTo(_WomenTopsPageState._priceValue(a.product.price)),
      );
    }
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _FavoritesTopBar(),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Text(
                        'Favorites',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 30,
                          height: 1,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 38,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: const [
                          _CategoryChip(label: 'Summer'),
                          SizedBox(width: 8),
                          _CategoryChip(label: 'T-Shirts'),
                          SizedBox(width: 8),
                          _CategoryChip(label: 'Shirts'),
                          SizedBox(width: 8),
                          _CategoryChip(label: 'Dresses'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    _FavoritesToolsBar(
                      gridMode: _gridMode,
                      sortMode: _sortMode,
                      onSortSelected: (sortMode) {
                        setState(() => _sortMode = sortMode);
                      },
                      onViewModePressed: () {
                        setState(() => _gridMode = !_gridMode);
                      },
                    ),
                    Expanded(
                      child: FutureBuilder<List<FavoriteItem>>(
                        future: _favoritesLoad,
                        builder: (context, snapshot) {
                          final favorites = _sortedFavorites(
                            snapshot.data ?? const [],
                          );
                          if (favorites.isEmpty) {
                            return RefreshIndicator(
                              onRefresh: _refresh,
                              child: ListView(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  80,
                                  16,
                                  104,
                                ),
                                children: const [
                                  Center(
                                    child: Text(
                                      'No favorite products yet.',
                                      style: TextStyle(
                                        color: Color(0xFF9B9B9B),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }

                          return RefreshIndicator(
                            onRefresh: _refresh,
                            child: _gridMode
                                ? GridView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      16,
                                      16,
                                      104,
                                    ),
                                    itemCount: favorites.length,
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: 2,
                                          crossAxisSpacing: 14,
                                          mainAxisSpacing: 18,
                                          childAspectRatio: 0.57,
                                        ),
                                    itemBuilder: (context, index) {
                                      return _FavoriteGridCard(
                                        favorite: favorites[index],
                                        onRemove: _removeFavorite,
                                      );
                                    },
                                  )
                                : ListView.separated(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      16,
                                      16,
                                      104,
                                    ),
                                    itemCount: favorites.length,
                                    separatorBuilder: (_, index) =>
                                        const SizedBox(height: 16),
                                    itemBuilder: (context, index) {
                                      return _FavoriteProductCard(
                                        favorite: favorites[index],
                                        onRemove: _removeFavorite,
                                      );
                                    },
                                  ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _BottomNavigation(activeIndex: 3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FavoritesTopBar extends StatelessWidget {
  const _FavoritesTopBar();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Align(
        alignment: Alignment.centerRight,
        child: IconButton(
          onPressed: () {},
          icon: const Icon(Icons.search, size: 22),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        ),
      ),
    );
  }
}

class _FavoritesToolsBar extends StatelessWidget {
  const _FavoritesToolsBar({
    required this.gridMode,
    required this.sortMode,
    required this.onSortSelected,
    required this.onViewModePressed,
  });

  final bool gridMode;
  final _SortMode sortMode;
  final ValueChanged<_SortMode> onSortSelected;
  final VoidCallback onViewModePressed;

  Future<void> _showSortSheet(BuildContext context) async {
    final selected = await showModalBottomSheet<_SortMode>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.34),
      builder: (_) => _SortBySheet(selectedMode: sortMode),
    );
    if (selected != null) onSortSelected(selected);
  }

  void _showFilterSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.34),
      builder: (_) => const _FilterSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          InkWell(
            onTap: () => _showFilterSheet(context),
            borderRadius: BorderRadius.circular(4),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Row(
                children: [
                  Icon(Icons.filter_list, size: 18, color: AppColors.text),
                  SizedBox(width: 7),
                  Text(
                    'Filters',
                    style: TextStyle(
                      color: Color(0xFF6E6E6E),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          InkWell(
            onTap: () => _showSortSheet(context),
            borderRadius: BorderRadius.circular(4),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Row(
                children: [
                  Icon(Icons.swap_vert, size: 18, color: AppColors.text),
                  SizedBox(width: 7),
                  Text(
                    'Price: lowest to high',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          InkWell(
            onTap: onViewModePressed,
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                gridMode ? Icons.view_list : Icons.view_module,
                size: 23,
                color: Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FavoriteProductCard extends StatelessWidget {
  const _FavoriteProductCard({required this.favorite, required this.onRemove});

  final FavoriteItem favorite;
  final ValueChanged<FavoriteItem> onRemove;

  @override
  Widget build(BuildContext context) {
    final item = favorite.product;
    return SizedBox(
      height: favorite.soldOut ? 146 : 118,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: favorite.soldOut ? const Color(0xFFF2F2F2) : Colors.white,
            borderRadius: BorderRadius.circular(8),
            clipBehavior: Clip.antiAlias,
            elevation: favorite.soldOut ? 0 : 2,
            shadowColor: const Color(0x19000000),
            child: InkWell(
              onTap: () => _openProductDetail(context, item),
              child: Row(
                children: [
                  SizedBox(
                    width: 112,
                    height: 118,
                    child: Opacity(
                      opacity: favorite.soldOut ? 0.45 : 1,
                      child: _ProductImage(
                        image: item.image,
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 54, 9),
                      child: Opacity(
                        opacity: favorite.soldOut ? 0.5 : 1,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.brand,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF9B9B9B),
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.text,
                                fontSize: 16,
                                height: 1.05,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  'Color: ${favorite.color}',
                                  style: const TextStyle(
                                    color: Color(0xFF9B9B9B),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 18),
                                Text(
                                  'Size: ${favorite.size}',
                                  style: const TextStyle(
                                    color: Color(0xFF9B9B9B),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Row(
                              children: [
                                Text(
                                  item.price,
                                  style: const TextStyle(
                                    color: AppColors.text,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0,
                                  ),
                                ),
                                const Spacer(),
                                _RatingStars(
                                  rating: item.rating,
                                  reviewCount: item.reviewCount,
                                ),
                                const SizedBox(width: 8),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: IconButton(
              onPressed: () => onRemove(favorite),
              icon: const Icon(Icons.close, color: Color(0xFFBDBDBD), size: 20),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            ),
          ),
          if (favorite.soldOut)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Text(
                'Sorry, this item is currently sold out',
                style: const TextStyle(
                  color: Color(0xFF9B9B9B),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            )
          else
            Positioned(
              right: -2,
              bottom: -10,
              child: InkWell(
                onTap: () => _addProductToBag(
                  context,
                  BagItem(
                    product: favorite.product,
                    size: favorite.size,
                    color: favorite.color,
                  ),
                ),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: AppColors.red,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x2AE52C24),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.shopping_bag_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FavoriteGridCard extends StatelessWidget {
  const _FavoriteGridCard({required this.favorite, required this.onRemove});

  final FavoriteItem favorite;
  final ValueChanged<FavoriteItem> onRemove;

  @override
  Widget build(BuildContext context) {
    final item = favorite.product;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Opacity(
          opacity: favorite.soldOut ? 0.45 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: InkWell(
                          onTap: () => _openProductDetail(context, item),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              _ProductImage(
                                image: item.image,
                                fit: BoxFit.cover,
                                alignment: Alignment.topCenter,
                              ),
                              if (item.badge.isNotEmpty)
                                Positioned(
                                  top: 8,
                                  left: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.red,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      item.badge,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (!favorite.soldOut)
                      Positioned(
                        right: -2,
                        bottom: -20,
                        child: InkWell(
                          onTap: () => _addProductToBag(
                            context,
                            BagItem(
                              product: favorite.product,
                              size: favorite.size,
                              color: favorite.color,
                            ),
                          ),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: const BoxDecoration(
                              color: AppColors.red,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0x2AE52C24),
                                  blurRadius: 10,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.shopping_bag_outlined,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 7),
              Padding(
                padding: const EdgeInsets.only(right: 44),
                child: _RatingStars(
                  rating: item.rating,
                  reviewCount: item.reviewCount,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                item.brand,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF9B9B9B),
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 16,
                  height: 1.05,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  Text(
                    'Color: ${favorite.color}',
                    style: const TextStyle(
                      color: Color(0xFF9B9B9B),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Size: ${favorite.size}',
                    style: const TextStyle(
                      color: Color(0xFF9B9B9B),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                item.price,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: IconButton(
            onPressed: () => onRemove(favorite),
            icon: const Icon(Icons.close, color: Color(0xFFBDBDBD), size: 19),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          ),
        ),
        if (favorite.soldOut)
          Positioned(
            left: 0,
            right: 0,
            bottom: 58,
            child: Text(
              'Sorry, this item is currently\nsold out',
              style: const TextStyle(
                color: Color(0xFF9B9B9B),
                fontSize: 11,
                height: 1.15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }
}

class _RatingStars extends StatelessWidget {
  const _RatingStars({required this.rating, required this.reviewCount});

  final int rating;
  final int reviewCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var index = 0; index < 5; index++)
          Icon(
            Icons.star,
            color: index < rating
                ? const Color(0xFFFFBA49)
                : const Color(0xFFD9D9D9),
            size: 12,
          ),
        const SizedBox(width: 3),
        Text(
          '($reviewCount)',
          style: const TextStyle(color: Color(0xFF9B9B9B), fontSize: 9),
        ),
      ],
    );
  }
}

class _CategoryItemList extends StatelessWidget {
  const _CategoryItemList({
    required this.items,
    required this.itemHeight,
    required this.fontSize,
    required this.onItemTap,
  });

  final List<String> items;
  final double itemHeight;
  final double fontSize;
  final ValueChanged<String> onItemTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Column(
        children: [
          for (var index = 0; index < items.length; index++) ...[
            InkWell(
              onTap: () => onItemTap(items[index]),
              child: SizedBox(
                height: itemHeight,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: Text(
                      items[index],
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: fontSize,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (index != items.length - 1)
              const Divider(height: 1, thickness: 1, color: Color(0xFFE9E9E9)),
          ],
        ],
      ),
    );
  }
}

class _CategoryTabs extends StatelessWidget {
  const _CategoryTabs();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: Row(
        children: const [
          _CategoryTab(label: 'Women', active: true),
          _CategoryTab(label: 'Men'),
          _CategoryTab(label: 'Kids'),
        ],
      ),
    );
  }
}

class _CategoryTab extends StatelessWidget {
  const _CategoryTab({required this.label, this.active = false});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Center(
            child: Text(
              label,
              style: TextStyle(
                color: active ? AppColors.text : const Color(0xFF5F5F5F),
                fontSize: 14,
                fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                letterSpacing: 0,
              ),
            ),
          ),
          if (active)
            Container(
              height: 3,
              decoration: const BoxDecoration(color: AppColors.red),
            ),
        ],
      ),
    );
  }
}

class _SummerSalesBanner extends StatelessWidget {
  const _SummerSalesBanner();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.red,
      borderRadius: BorderRadius.circular(5),
      child: const SizedBox(
        height: 100,
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'SUMMER SALES',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Up to 50% off',
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CategoryData {
  const CategoryData({
    required this.title,
    required this.image,
    required this.alignment,
  });

  final String title;
  final String image;
  final Alignment alignment;
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.data, this.onTap});

  final CategoryData data;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(5),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 108,
          child: Row(
            children: [
              Expanded(
                flex: 50,
                child: Padding(
                  padding: const EdgeInsets.only(left: 24),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      data.title,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 50,
                child: Image.asset(
                  data.image,
                  height: double.infinity,
                  fit: BoxFit.cover,
                  alignment: data.alignment,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class UserProfile {
  const UserProfile({
    required this.fullName,
    required this.email,
    this.avatarUrl = '',
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final user = json['user'] ?? json['profile'] ?? json['data'];
    final data = user is Map<String, dynamic> ? user : json;
    return UserProfile(
      fullName:
          data['fullName'] as String? ??
          data['name'] as String? ??
          data['username'] as String? ??
          '',
      email: data['email'] as String? ?? data['gmail'] as String? ?? '',
      avatarUrl:
          data['avatarUrl'] as String? ??
          data['imageUrl'] as String? ??
          data['photoUrl'] as String? ??
          '',
    );
  }

  final String fullName;
  final String email;
  final String avatarUrl;

  String get displayName {
    if (fullName.trim().isNotEmpty) return fullName.trim();
    if (email.contains('@')) return email.split('@').first;
    return 'User';
  }
}

class ProfileRepository {
  ProfileRepository._();

  static Future<UserProfile> load() async {
    final fallback = await _fallbackProfile();
    final token = await TokenStore.getToken();
    if (token == null) {
      return fallback;
    }

    final headers = {
      'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': 'true',
      'Authorization': 'Bearer $token',
    };
    final endpoints = [
      Uri.parse('${AuthApi.baseUrl}/api/auth/me'),
      Uri.parse('${AuthApi.baseUrl}/api/users/me'),
      Uri.parse('${AuthApi.baseUrl}/api/profile'),
    ];

    for (final uri in endpoints) {
      try {
        final response = await http
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 12));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          continue;
        }
        final decoded = jsonDecode(response.body);
        if (decoded is! Map<String, dynamic>) continue;
        final profile = UserProfile.fromJson(decoded);
        await TokenStore.saveProfile(
          fullName: profile.fullName,
          email: profile.email,
          avatarUrl: profile.avatarUrl,
        );
        return UserProfile(
          fullName: profile.fullName.isNotEmpty
              ? profile.fullName
              : fallback.fullName,
          email: profile.email.isNotEmpty ? profile.email : fallback.email,
          avatarUrl: profile.avatarUrl.isNotEmpty
              ? profile.avatarUrl
              : fallback.avatarUrl,
        );
      } catch (_) {
        continue;
      }
    }

    return fallback;
  }

  static Future<UserProfile> _fallbackProfile() async {
    final fullName = await TokenStore.getFullName() ?? '';
    final email = await TokenStore.getEmail() ?? '';
    final avatarUrl = await TokenStore.getAvatarUrl() ?? '';
    return UserProfile(fullName: fullName, email: email, avatarUrl: avatarUrl);
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<UserProfile> _profileLoad;

  @override
  void initState() {
    super.initState();
    _profileLoad = ProfileRepository.load();
  }

  Future<void> _refresh() async {
    final next = ProfileRepository.load();
    setState(() => _profileLoad = next);
    await next;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _ProfileTopBar(),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
                      child: Text(
                        'My profile',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 34,
                          height: 1,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Expanded(
                      child: FutureBuilder<UserProfile>(
                        future: _profileLoad,
                        builder: (context, snapshot) {
                          final profile =
                              snapshot.data ??
                              const UserProfile(fullName: '', email: '');
                          return RefreshIndicator(
                            onRefresh: _refresh,
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(
                                14,
                                0,
                                14,
                                112,
                              ),
                              children: [
                                _ProfileHeader(profile: profile),
                                const SizedBox(height: 38),
                                _ProfileMenuRow(
                                  title: 'My orders',
                                  subtitle: 'Already have 12 orders',
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => const MyOrdersPage(),
                                      ),
                                    );
                                  },
                                ),
                                const _ProfileMenuRow(
                                  title: 'Shipping addresses',
                                  subtitle: '3 addresses',
                                ),
                                const _ProfileMenuRow(
                                  title: 'Payment methods',
                                  subtitle: 'Visa **34',
                                ),
                                const _ProfileMenuRow(
                                  title: 'Promocodes',
                                  subtitle: 'You have special promocodes',
                                ),
                                const _ProfileMenuRow(
                                  title: 'My reviews',
                                  subtitle: 'Reviews for 4 items',
                                ),
                                const _ProfileMenuRow(
                                  title: 'Settings',
                                  subtitle: 'Notifications, password',
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _BottomNavigation(activeIndex: 4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileTopBar extends StatelessWidget {
  const _ProfileTopBar();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Align(
        alignment: Alignment.centerRight,
        child: IconButton(
          onPressed: () {},
          icon: const Icon(Icons.search, size: 22),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          radius: 32,
          backgroundColor: AppColors.red.withValues(alpha: 0.14),
          backgroundImage: profile.avatarUrl.isEmpty
              ? null
              : NetworkImage(profile.avatarUrl),
          child: profile.avatarUrl.isEmpty
              ? const Icon(Icons.person, color: AppColors.red, size: 32)
              : null,
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                profile.email.isEmpty ? 'No email available' : profile.email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF9B9B9B),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileMenuRow extends StatelessWidget {
  const _ProfileMenuRow({
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 74,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFEFEFEF))),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Color(0xFF9B9B9B),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFF9B9B9B), size: 24),
          ],
        ),
      ),
    );
  }
}

enum OrderStatusFilter { delivered, processing, cancelled }

class OrderItem {
  const OrderItem({
    required this.id,
    required this.trackingNumber,
    required this.quantity,
    required this.totalAmount,
    required this.status,
    required this.date,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] ?? json['orderItems'] ?? json['products'];
    final quantityFromItems = rawItems is List
        ? rawItems.fold<int>(
            0,
            (sum, item) =>
                sum +
                (item is Map<String, dynamic>
                    ? ProductData._priceAsNumber(item['quantity'])?.round() ?? 1
                    : 1),
          )
        : null;
    final rawDate =
        json['date'] ??
        json['createdAt'] ??
        json['orderDate'] ??
        json['createdDate'];
    return OrderItem(
      id:
          (json['orderNumber'] ?? json['orderNo'] ?? json['code'] ?? json['id'])
              ?.toString() ??
          '1947034',
      trackingNumber:
          (json['trackingNumber'] ?? json['trackingNo'] ?? json['tracking'])
              ?.toString() ??
          'IW3475453455',
      quantity:
          ProductData._priceAsNumber(
            json['quantity'] ?? json['totalQuantity'],
          )?.round() ??
          quantityFromItems ??
          1,
      totalAmount:
          ProductData._priceAsNumber(
            json['totalAmount'] ?? json['total'] ?? json['amount'],
          ) ??
          0,
      status: _statusFromText(
        (json['status'] ?? json['orderStatus'])?.toString(),
      ),
      date: rawDate is String
          ? DateTime.tryParse(rawDate) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  final String id;
  final String trackingNumber;
  final int quantity;
  final num totalAmount;
  final OrderStatusFilter status;
  final DateTime date;

  String get statusLabel {
    return switch (status) {
      OrderStatusFilter.delivered => 'Delivered',
      OrderStatusFilter.processing => 'Processing',
      OrderStatusFilter.cancelled => 'Cancelled',
    };
  }

  String get displayDate {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day-$month-${date.year}';
  }

  static OrderStatusFilter _statusFromText(String? value) {
    final status = value?.toLowerCase() ?? '';
    if (status.contains('cancel')) return OrderStatusFilter.cancelled;
    if (status.contains('process') ||
        status.contains('pending') ||
        status.contains('ship')) {
      return OrderStatusFilter.processing;
    }
    return OrderStatusFilter.delivered;
  }
}

class OrdersRepository {
  OrdersRepository._();

  static Future<List<OrderItem>> load() async {
    final token = await TokenStore.getToken();
    final headers = {
      'Content-Type': 'application/json',
      'ngrok-skip-browser-warning': 'true',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    final endpoints = [
      Uri.parse('${AuthApi.baseUrl}/api/orders'),
      Uri.parse('${AuthApi.baseUrl}/api/my-orders'),
      Uri.parse('${AuthApi.baseUrl}/api/users/me/orders'),
    ];

    for (final uri in endpoints) {
      try {
        final response = await http
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 12));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          continue;
        }
        final decoded = jsonDecode(response.body);
        final rawOrders = decoded is List
            ? decoded
            : decoded is Map<String, dynamic>
            ? decoded['orders'] ?? decoded['data'] ?? decoded['content']
            : null;
        if (rawOrders is! List) continue;
        return rawOrders
            .whereType<Map<String, dynamic>>()
            .map(OrderItem.fromJson)
            .toList();
      } catch (_) {
        continue;
      }
    }

    return const [];
  }
}

class MyOrdersPage extends StatefulWidget {
  const MyOrdersPage({super.key});

  @override
  State<MyOrdersPage> createState() => _MyOrdersPageState();
}

class _MyOrdersPageState extends State<MyOrdersPage> {
  late Future<List<OrderItem>> _ordersLoad;
  OrderStatusFilter _status = OrderStatusFilter.delivered;

  @override
  void initState() {
    super.initState();
    _ordersLoad = OrdersRepository.load();
  }

  Future<void> _refresh() async {
    final next = OrdersRepository.load();
    setState(() => _ordersLoad = next);
    await next;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 390),
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _OrdersTopBar(),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Text(
                        'My Orders',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 30,
                          height: 1,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _OrderStatusTabs(
                        selected: _status,
                        onSelected: (status) =>
                            setState(() => _status = status),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Expanded(
                      child: FutureBuilder<List<OrderItem>>(
                        future: _ordersLoad,
                        builder: (context, snapshot) {
                          final orders = (snapshot.data ?? const <OrderItem>[])
                              .where((order) => order.status == _status)
                              .toList();
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          return RefreshIndicator(
                            onRefresh: _refresh,
                            child: orders.isEmpty
                                ? ListView(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      96,
                                      16,
                                      112,
                                    ),
                                    children: const [
                                      Center(
                                        child: Text(
                                          'No orders found.',
                                          style: TextStyle(
                                            color: Color(0xFF9B9B9B),
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : ListView.separated(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      0,
                                      16,
                                      112,
                                    ),
                                    itemCount: orders.length,
                                    separatorBuilder: (_, index) =>
                                        const SizedBox(height: 20),
                                    itemBuilder: (context, index) {
                                      return _OrderCard(order: orders[index]);
                                    },
                                  ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _BottomNavigation(activeIndex: 4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrdersTopBar extends StatelessWidget {
  const _OrdersTopBar();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.chevron_left, size: 26),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              onPressed: () {},
              icon: const Icon(Icons.search, size: 22),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderStatusTabs extends StatelessWidget {
  const _OrderStatusTabs({required this.selected, required this.onSelected});

  final OrderStatusFilter selected;
  final ValueChanged<OrderStatusFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _OrderStatusTab(
          label: 'Delivered',
          active: selected == OrderStatusFilter.delivered,
          onTap: () => onSelected(OrderStatusFilter.delivered),
        ),
        const Spacer(),
        _OrderStatusTab(
          label: 'Processing',
          active: selected == OrderStatusFilter.processing,
          onTap: () => onSelected(OrderStatusFilter.processing),
        ),
        const Spacer(),
        _OrderStatusTab(
          label: 'Cancelled',
          active: selected == OrderStatusFilter.cancelled,
          onTap: () => onSelected(OrderStatusFilter.cancelled),
        ),
      ],
    );
  }
}

class _OrderStatusTab extends StatelessWidget {
  const _OrderStatusTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.text : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : AppColors.text,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final OrderItem order;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 132,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Order №${order.id}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
                  ),
                ),
              ),
              Text(
                order.displayDate,
                style: const TextStyle(
                  color: Color(0xFF9B9B9B),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text(
                'Tracking number:',
                style: TextStyle(
                  color: Color(0xFF9B9B9B),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  order.trackingNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text(
                'Quantity:',
                style: TextStyle(
                  color: Color(0xFF9B9B9B),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${order.quantity}',
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              const Text(
                'Total Amount:',
                style: TextStyle(
                  color: Color(0xFF9B9B9B),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                ProductData._formatPrice(order.totalAmount),
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              SizedBox(
                width: 80,
                height: 30,
                child: OutlinedButton(
                  onPressed: () {},
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.text,
                    side: const BorderSide(color: AppColors.text),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    padding: EdgeInsets.zero,
                  ),
                  child: const Text(
                    'Details',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Text(
                order.statusLabel,
                style: TextStyle(
                  color: order.status == OrderStatusFilter.cancelled
                      ? AppColors.red
                      : const Color(0xFF2AA952),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({required this.activeIndex});

  final int activeIndex;

  void _select(BuildContext context, int index) {
    if (index == activeIndex) return;
    if (index == 0) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainPage()),
        (route) => false,
      );
      return;
    }
    if (index == 1) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const CategoriesPage()),
        (route) => false,
      );
      return;
    }
    if (index == 2) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const BagPage()),
        (route) => false,
      );
      return;
    }
    if (index == 3) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const FavoritesPage()),
        (route) => false,
      );
      return;
    }
    if (index == 4) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const ProfilePage()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 82,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        boxShadow: [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(
                icon: Icons.home,
                label: 'Home',
                active: activeIndex == 0,
                onTap: () => _select(context, 0),
              ),
              _NavItem(
                icon: Icons.shopping_cart_outlined,
                label: 'Shop',
                active: activeIndex == 1,
                onTap: () => _select(context, 1),
              ),
              _NavItem(
                icon: Icons.shopping_bag_outlined,
                label: 'Bag',
                active: activeIndex == 2,
                onTap: () => _select(context, 2),
              ),
              _NavItem(
                icon: activeIndex == 3 ? Icons.favorite : Icons.favorite_border,
                label: 'Favorites',
                active: activeIndex == 3,
                onTap: () => _select(context, 3),
              ),
              _NavItem(
                icon: Icons.person_outline,
                label: 'Profile',
                active: activeIndex == 4,
                onTap: () => _select(context, 4),
              ),
            ],
          ),
          const Spacer(),
          Container(
            width: 108,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.red : const Color(0xFF9B9B9B);
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 58,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: active ? 27 : 24),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: color,
                fontSize: 9,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
