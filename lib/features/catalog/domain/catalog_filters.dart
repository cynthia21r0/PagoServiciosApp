import 'entities/catalog_product.dart';

enum PriceRangeFilter { all, under50, from51To150, from151To500, over500 }

enum ChargeTypeFilter { all, fixed, open }

enum CatalogSortOption { nameAsc, priceAsc, priceDesc }

extension PriceRangeFilterX on PriceRangeFilter {
  String get label {
    switch (this) {
      case PriceRangeFilter.all:
        return 'Cualquier precio';
      case PriceRangeFilter.under50:
        return 'Hasta \$50';
      case PriceRangeFilter.from51To150:
        return '\$51 – \$150';
      case PriceRangeFilter.from151To500:
        return '\$151 – \$500';
      case PriceRangeFilter.over500:
        return 'Más de \$500';
    }
  }
}

extension ChargeTypeFilterX on ChargeTypeFilter {
  String get label {
    switch (this) {
      case ChargeTypeFilter.all:
        return 'Todos los cobros';
      case ChargeTypeFilter.fixed:
        return 'Precio fijo';
      case ChargeTypeFilter.open:
        return 'Monto abierto';
    }
  }
}

extension CatalogSortOptionX on CatalogSortOption {
  String get label {
    switch (this) {
      case CatalogSortOption.nameAsc:
        return 'Nombre (A–Z)';
      case CatalogSortOption.priceAsc:
        return 'Menor precio';
      case CatalogSortOption.priceDesc:
        return 'Mayor precio';
    }
  }
}

class CatalogSubcategoryDef {
  const CatalogSubcategoryDef({required this.id, required this.label});

  final String id;
  final String label;
}

class CatalogCategoryDef {
  const CatalogCategoryDef({
    required this.id,
    required this.label,
    this.subcategories = const [],
  });

  final String id;
  final String label;
  final List<CatalogSubcategoryDef> subcategories;
}

class CatalogFilterOption {
  const CatalogFilterOption({
    required this.id,
    required this.label,
    required this.count,
  });

  final String id;
  final String label;
  final int count;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CatalogFilterOption &&
          id == other.id &&
          label == other.label &&
          count == other.count;

  @override
  int get hashCode => Object.hash(id, label, count);
}

class CatalogClassification {
  const CatalogClassification({
    required this.categoryId,
    required this.categoryLabel,
    required this.subcategoryId,
    required this.subcategoryLabel,
  });

  final String categoryId;
  final String categoryLabel;
  final String subcategoryId;
  final String subcategoryLabel;

  String get displayPath => subcategoryLabel.isNotEmpty
      ? '$categoryLabel › $subcategoryLabel'
      : categoryLabel;
}

const List<CatalogCategoryDef> kCatalogCategories = [
  CatalogCategoryDef(id: 'all', label: 'Todos'),
  CatalogCategoryDef(
    id: 'recargas',
    label: 'Recargas',
    subcategories: [
      CatalogSubcategoryDef(id: 'telcel', label: 'Telcel'),
      CatalogSubcategoryDef(id: 'movistar', label: 'Movistar'),
      CatalogSubcategoryDef(id: 'att', label: 'AT&T'),
      CatalogSubcategoryDef(id: 'unefon', label: 'Unefon'),
      CatalogSubcategoryDef(id: 'virgin', label: 'Virgin Mobile'),
      CatalogSubcategoryDef(id: 'omv', label: 'Otras compañías (OMV)'),
    ],
  ),
  CatalogCategoryDef(
    id: 'servicios',
    label: 'Pago de servicios',
    subcategories: [
      CatalogSubcategoryDef(id: 'hogar', label: 'Luz, TV, Teléfono y Gas'),
      CatalogSubcategoryDef(id: 'agua', label: 'Agua potable'),
      CatalogSubcategoryDef(id: 'gobierno', label: 'Gobierno e impuestos'),
    ],
  ),
  CatalogCategoryDef(
    id: 'juegos',
    label: 'Juegos',
    subcategories: [
      CatalogSubcategoryDef(id: 'videojuegos', label: 'Videojuegos y pines'),
      CatalogSubcategoryDef(id: 'apuestas', label: 'Apuestas deportivas'),
    ],
  ),
  CatalogCategoryDef(
    id: 'digital',
    label: 'Tarjetas y digital',
    subcategories: [
      CatalogSubcategoryDef(id: 'streaming', label: 'Streaming y música'),
      CatalogSubcategoryDef(id: 'tiendas', label: 'Tiendas y regalo'),
      CatalogSubcategoryDef(id: 'software', label: 'Software y antivirus'),
    ],
  ),
  CatalogCategoryDef(
    id: 'entretenimiento',
    label: 'Cine y parques',
    subcategories: [
      CatalogSubcategoryDef(id: 'cine', label: 'Cine'),
      CatalogSubcategoryDef(id: 'parques', label: 'Parques y atracciones'),
    ],
  ),
  CatalogCategoryDef(id: 'internet', label: 'Internet prepagado'),
  CatalogCategoryDef(
    id: 'transporte',
    label: 'Transporte y TAG',
    subcategories: [
      CatalogSubcategoryDef(id: 'tag', label: 'Peaje y TAG'),
      CatalogSubcategoryDef(id: 'autobuses', label: 'Autobuses'),
    ],
  ),
  CatalogCategoryDef(id: 'finanzas', label: 'Bancos y finanzas'),
  CatalogCategoryDef(id: 'catalogo_ventas', label: 'Ventas por catálogo'),
];

const List<String> _gamingKeywords = [
  'xbox',
  'playstation',
  'free fire',
  'fortnite',
  'roblox',
  'minecraft',
  'nintendo',
  'razer',
  'blizzard',
  'call of duty',
];

const List<String> _streamingKeywords = [
  'netflix',
  'prime video',
  'spotify',
  'vix',
  'youtube',
];

const List<String> _softwareKeywords = [
  'kaspersky',
  'norton',
  'bitdefender',
  'mcafee',
  'microsoft',
  'facturafiel',
];

const List<String> _cineKeywords = ['cinepolis', 'cinemex', 'cinedot'];
const List<String> _tagKeywords = ['pase', 'televia', 'easytrip'];

String normalizeCatalogText(String value) {
  const accents = {
    'á': 'a',
    'à': 'a',
    'ä': 'a',
    'â': 'a',
    'é': 'e',
    'è': 'e',
    'ë': 'e',
    'ê': 'e',
    'í': 'i',
    'ì': 'i',
    'ï': 'i',
    'î': 'i',
    'ó': 'o',
    'ò': 'o',
    'ö': 'o',
    'ô': 'o',
    'ú': 'u',
    'ù': 'u',
    'ü': 'u',
    'û': 'u',
    'ñ': 'n',
  };
  final lower = value.toLowerCase();
  final buffer = StringBuffer();
  for (final codeUnit in lower.runes) {
    final ch = String.fromCharCode(codeUnit);
    buffer.write(accents[ch] ?? ch);
  }
  return buffer
      .toString()
      .replaceAll(RegExp(r'[&\-_/]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

bool _includesAny(String text, List<String> keywords) =>
    keywords.any(text.contains);

CatalogClassification classifyCatalogProduct(CatalogProduct product) {
  final cat = product.idCatTipoServicio.trim();
  final normService = normalizeCatalogText(product.servicio);
  final normName = normalizeCatalogText(product.nombreProducto);
  final combined = '$normService $normName';

  if (normService.contains('afore') || normService.contains('sar')) {
    return const CatalogClassification(
      categoryId: 'finanzas',
      categoryLabel: 'Bancos y finanzas',
      subcategoryId: 'all',
      subcategoryLabel: '',
    );
  }

  switch (cat) {
    case '2':
      return const CatalogClassification(
        categoryId: 'recargas',
        categoryLabel: 'Recargas',
        subcategoryId: 'telcel',
        subcategoryLabel: 'Telcel',
      );
    case '1':
      return const CatalogClassification(
        categoryId: 'recargas',
        categoryLabel: 'Recargas',
        subcategoryId: 'movistar',
        subcategoryLabel: 'Movistar',
      );
    case '3':
      return const CatalogClassification(
        categoryId: 'recargas',
        categoryLabel: 'Recargas',
        subcategoryId: 'att',
        subcategoryLabel: 'AT&T',
      );
    case '4':
      return const CatalogClassification(
        categoryId: 'recargas',
        categoryLabel: 'Recargas',
        subcategoryId: 'unefon',
        subcategoryLabel: 'Unefon',
      );
    case '12':
      return const CatalogClassification(
        categoryId: 'recargas',
        categoryLabel: 'Recargas',
        subcategoryId: 'virgin',
        subcategoryLabel: 'Virgin Mobile',
      );
    case '13':
      return const CatalogClassification(
        categoryId: 'recargas',
        categoryLabel: 'Recargas',
        subcategoryId: 'omv',
        subcategoryLabel: 'Otras compañías (OMV)',
      );
    case '5':
      return const CatalogClassification(
        categoryId: 'servicios',
        categoryLabel: 'Pago de servicios',
        subcategoryId: 'hogar',
        subcategoryLabel: 'Luz, TV, Teléfono y Gas',
      );
    case '15':
      return const CatalogClassification(
        categoryId: 'servicios',
        categoryLabel: 'Pago de servicios',
        subcategoryId: 'agua',
        subcategoryLabel: 'Agua potable',
      );
    case '7':
      return const CatalogClassification(
        categoryId: 'servicios',
        categoryLabel: 'Pago de servicios',
        subcategoryId: 'gobierno',
        subcategoryLabel: 'Gobierno e impuestos',
      );
    case '16':
      return const CatalogClassification(
        categoryId: 'juegos',
        categoryLabel: 'Juegos',
        subcategoryId: 'apuestas',
        subcategoryLabel: 'Apuestas deportivas',
      );
    case '11':
      if (_includesAny(combined, _gamingKeywords)) {
        return const CatalogClassification(
          categoryId: 'juegos',
          categoryLabel: 'Juegos',
          subcategoryId: 'videojuegos',
          subcategoryLabel: 'Videojuegos y pines',
        );
      }
      if (_includesAny(combined, _cineKeywords)) {
        return const CatalogClassification(
          categoryId: 'entretenimiento',
          categoryLabel: 'Cine y parques',
          subcategoryId: 'cine',
          subcategoryLabel: 'Cine',
        );
      }
      return const CatalogClassification(
        categoryId: 'entretenimiento',
        categoryLabel: 'Cine y parques',
        subcategoryId: 'parques',
        subcategoryLabel: 'Parques y atracciones',
      );
    case '10':
      if (_includesAny(combined, _streamingKeywords)) {
        return const CatalogClassification(
          categoryId: 'digital',
          categoryLabel: 'Tarjetas y digital',
          subcategoryId: 'streaming',
          subcategoryLabel: 'Streaming y música',
        );
      }
      if (_includesAny(combined, _softwareKeywords)) {
        return const CatalogClassification(
          categoryId: 'digital',
          categoryLabel: 'Tarjetas y digital',
          subcategoryId: 'software',
          subcategoryLabel: 'Software y antivirus',
        );
      }
      return const CatalogClassification(
        categoryId: 'digital',
        categoryLabel: 'Tarjetas y digital',
        subcategoryId: 'tiendas',
        subcategoryLabel: 'Tiendas y regalo',
      );
    case '19':
      return const CatalogClassification(
        categoryId: 'internet',
        categoryLabel: 'Internet prepagado',
        subcategoryId: 'all',
        subcategoryLabel: '',
      );
    case '18':
      if (_includesAny(combined, _tagKeywords)) {
        return const CatalogClassification(
          categoryId: 'transporte',
          categoryLabel: 'Transporte y TAG',
          subcategoryId: 'tag',
          subcategoryLabel: 'Peaje y TAG',
        );
      }
      return const CatalogClassification(
        categoryId: 'transporte',
        categoryLabel: 'Transporte y TAG',
        subcategoryId: 'autobuses',
        subcategoryLabel: 'Autobuses',
      );
    case '8':
    case '50':
    case '60':
      return const CatalogClassification(
        categoryId: 'finanzas',
        categoryLabel: 'Bancos y finanzas',
        subcategoryId: 'all',
        subcategoryLabel: '',
      );
    case '9':
      return const CatalogClassification(
        categoryId: 'catalogo_ventas',
        categoryLabel: 'Ventas por catálogo',
        subcategoryId: 'all',
        subcategoryLabel: '',
      );
    default:
      return const CatalogClassification(
        categoryId: 'servicios',
        categoryLabel: 'Pago de servicios',
        subcategoryId: 'hogar',
        subcategoryLabel: 'Luz, TV, Teléfono y Gas',
      );
  }
}

bool matchesPriceRange(CatalogProduct product, PriceRangeFilter range) {
  if (range == PriceRangeFilter.all) return true;
  if (product.isOpenAmount) return false;
  final price = product.fixedPrice;
  if (price == null) return false;
  switch (range) {
    case PriceRangeFilter.all:
      return true;
    case PriceRangeFilter.under50:
      return price <= 50;
    case PriceRangeFilter.from51To150:
      return price > 50 && price <= 150;
    case PriceRangeFilter.from151To500:
      return price > 150 && price <= 500;
    case PriceRangeFilter.over500:
      return price > 500;
  }
}

bool matchesChargeType(CatalogProduct product, ChargeTypeFilter chargeType) {
  switch (chargeType) {
    case ChargeTypeFilter.all:
      return true;
    case ChargeTypeFilter.fixed:
      return !product.isOpenAmount;
    case ChargeTypeFilter.open:
      return product.isOpenAmount;
  }
}

bool matchesSearchQuery(CatalogProduct product, String query) {
  final normQuery = normalizeCatalogText(query);
  if (normQuery.isEmpty) return true;

  final classification = classifyCatalogProduct(product);
  final haystack = normalizeCatalogText(
    '${product.nombreProducto} ${product.servicio} ${classification.categoryLabel} ${classification.subcategoryLabel} ${product.legend}',
  );
  final compactHaystack = haystack.replaceAll(' ', '');
  final tokens = normQuery.split(' ').where((t) => t.isNotEmpty);

  return tokens.every((token) {
    final alias = token == 'att' ? 'at t' : token;
    return haystack.contains(alias) || compactHaystack.contains(token);
  });
}

List<CatalogProduct> sortCatalogProducts(
  List<CatalogProduct> products,
  CatalogSortOption sortBy,
) {
  final list = List<CatalogProduct>.from(products);
  if (sortBy == CatalogSortOption.nameAsc) {
    list.sort((a, b) {
      final s = a.servicio.toLowerCase().compareTo(b.servicio.toLowerCase());
      if (s != 0) return s;
      return a.nombreProducto
          .toLowerCase()
          .compareTo(b.nombreProducto.toLowerCase());
    });
    return list;
  }

  double priceVal(CatalogProduct p, double fallback) {
    if (p.isOpenAmount) return fallback;
    return p.fixedPrice ?? fallback;
  }

  if (sortBy == CatalogSortOption.priceAsc) {
    list.sort((a, b) {
      final diff =
          priceVal(a, double.maxFinite).compareTo(priceVal(b, double.maxFinite));
      if (diff != 0) return diff;
      return a.nombreProducto
          .toLowerCase()
          .compareTo(b.nombreProducto.toLowerCase());
    });
    return list;
  }

  list.sort((a, b) {
    final diff = priceVal(b, -1).compareTo(priceVal(a, -1));
    if (diff != 0) return diff;
    return a.nombreProducto
        .toLowerCase()
        .compareTo(b.nombreProducto.toLowerCase());
  });
  return list;
}
