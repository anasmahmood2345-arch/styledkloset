class Outfit {
  final String id;
  final String title;
  final String subtitle;
  final String category;
  final String imageUrl;
  final String palette;
  final String occasion;
  final String brand;
  final String gender;
  final String ageGroup;
  final num pricePkr;
  final String sizes;
  final String colors;
  final String productUrl;
  final String fabric;
  final String style;
  final String season;
  final String pattern;
  final String fit;

  const Outfit({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.imageUrl,
    required this.palette,
    required this.occasion,
    this.brand = '',
    this.gender = '',
    this.ageGroup = '',
    this.pricePkr = 0,
    this.sizes = '',
    this.colors = '',
    this.productUrl = '',
    this.fabric = '',
    this.style = '',
    this.season = '',
    this.pattern = '',
    this.fit = '',
  });

  factory Outfit.fromFirestore(Map<String, dynamic> data, String documentId) {
    String value(String key) => (data[key] ?? '').toString();
    return Outfit(
      id: value('id').isEmpty ? documentId : value('id'),
      title: value('name').isEmpty ? 'Untitled product' : value('name'),
      subtitle: [value('brand'), value('category'), value('gender')]
          .where((v) => v.isNotEmpty).join(' · '),
      category: value('category'),
      imageUrl: value('image_url'),
      palette: value('colors'),
      occasion: value('occasion'),
      brand: value('brand'),
      gender: value('gender'),
      ageGroup: value('age_group'),
      pricePkr: data['price_pkr'] is num ? data['price_pkr'] as num : num.tryParse(value('price_pkr')) ?? 0,
      sizes: value('sizes'),
      colors: value('colors'),
      productUrl: value('product_url'),
      fabric: value('fabric'),
      style: value('style'),
      season: value('season'),
      pattern: value('pattern'),
      fit: value('fit'),
    );
  }
}
