// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $LocalProductsTable extends LocalProducts
    with TableInfo<$LocalProductsTable, LocalProduct> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalProductsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _skuMeta = const VerificationMeta('sku');
  @override
  late final GeneratedColumn<String> sku = GeneratedColumn<String>(
    'sku',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _namaProductMeta = const VerificationMeta(
    'namaProduct',
  );
  @override
  late final GeneratedColumn<String> namaProduct = GeneratedColumn<String>(
    'nama_product',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryNameMeta = const VerificationMeta(
    'categoryName',
  );
  @override
  late final GeneratedColumn<String> categoryName = GeneratedColumn<String>(
    'category_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _satuanMeta = const VerificationMeta('satuan');
  @override
  late final GeneratedColumn<String> satuan = GeneratedColumn<String>(
    'satuan',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Pcs'),
  );
  static const VerificationMeta _fotoMeta = const VerificationMeta('foto');
  @override
  late final GeneratedColumn<String> foto = GeneratedColumn<String>(
    'foto',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hargaMeta = const VerificationMeta('harga');
  @override
  late final GeneratedColumn<double> harga = GeneratedColumn<double>(
    'harga',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _varianMeta = const VerificationMeta('varian');
  @override
  late final GeneratedColumn<String> varian = GeneratedColumn<String>(
    'varian',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stokMeta = const VerificationMeta('stok');
  @override
  late final GeneratedColumn<double> stok = GeneratedColumn<double>(
    'stok',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sku,
    namaProduct,
    categoryId,
    categoryName,
    satuan,
    foto,
    harga,
    varian,
    stok,
    isActive,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_products';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalProduct> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('sku')) {
      context.handle(
        _skuMeta,
        sku.isAcceptableOrUnknown(data['sku']!, _skuMeta),
      );
    }
    if (data.containsKey('nama_product')) {
      context.handle(
        _namaProductMeta,
        namaProduct.isAcceptableOrUnknown(
          data['nama_product']!,
          _namaProductMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_namaProductMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('category_name')) {
      context.handle(
        _categoryNameMeta,
        categoryName.isAcceptableOrUnknown(
          data['category_name']!,
          _categoryNameMeta,
        ),
      );
    }
    if (data.containsKey('satuan')) {
      context.handle(
        _satuanMeta,
        satuan.isAcceptableOrUnknown(data['satuan']!, _satuanMeta),
      );
    }
    if (data.containsKey('foto')) {
      context.handle(
        _fotoMeta,
        foto.isAcceptableOrUnknown(data['foto']!, _fotoMeta),
      );
    }
    if (data.containsKey('harga')) {
      context.handle(
        _hargaMeta,
        harga.isAcceptableOrUnknown(data['harga']!, _hargaMeta),
      );
    }
    if (data.containsKey('varian')) {
      context.handle(
        _varianMeta,
        varian.isAcceptableOrUnknown(data['varian']!, _varianMeta),
      );
    }
    if (data.containsKey('stok')) {
      context.handle(
        _stokMeta,
        stok.isAcceptableOrUnknown(data['stok']!, _stokMeta),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalProduct map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalProduct(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sku: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sku'],
      ),
      namaProduct: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nama_product'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      ),
      categoryName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_name'],
      ),
      satuan: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}satuan'],
      )!,
      foto: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}foto'],
      ),
      harga: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}harga'],
      )!,
      varian: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}varian'],
      ),
      stok: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}stok'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $LocalProductsTable createAlias(String alias) {
    return $LocalProductsTable(attachedDatabase, alias);
  }
}

class LocalProduct extends DataClass implements Insertable<LocalProduct> {
  final int id;
  final String? sku;
  final String namaProduct;
  final int? categoryId;
  final String? categoryName;
  final String satuan;
  final String? foto;
  final double harga;
  final String? varian;
  final double stok;
  final bool isActive;
  final DateTime updatedAt;
  const LocalProduct({
    required this.id,
    this.sku,
    required this.namaProduct,
    this.categoryId,
    this.categoryName,
    required this.satuan,
    this.foto,
    required this.harga,
    this.varian,
    required this.stok,
    required this.isActive,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || sku != null) {
      map['sku'] = Variable<String>(sku);
    }
    map['nama_product'] = Variable<String>(namaProduct);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<int>(categoryId);
    }
    if (!nullToAbsent || categoryName != null) {
      map['category_name'] = Variable<String>(categoryName);
    }
    map['satuan'] = Variable<String>(satuan);
    if (!nullToAbsent || foto != null) {
      map['foto'] = Variable<String>(foto);
    }
    map['harga'] = Variable<double>(harga);
    if (!nullToAbsent || varian != null) {
      map['varian'] = Variable<String>(varian);
    }
    map['stok'] = Variable<double>(stok);
    map['is_active'] = Variable<bool>(isActive);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  LocalProductsCompanion toCompanion(bool nullToAbsent) {
    return LocalProductsCompanion(
      id: Value(id),
      sku: sku == null && nullToAbsent ? const Value.absent() : Value(sku),
      namaProduct: Value(namaProduct),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      categoryName: categoryName == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryName),
      satuan: Value(satuan),
      foto: foto == null && nullToAbsent ? const Value.absent() : Value(foto),
      harga: Value(harga),
      varian: varian == null && nullToAbsent
          ? const Value.absent()
          : Value(varian),
      stok: Value(stok),
      isActive: Value(isActive),
      updatedAt: Value(updatedAt),
    );
  }

  factory LocalProduct.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalProduct(
      id: serializer.fromJson<int>(json['id']),
      sku: serializer.fromJson<String?>(json['sku']),
      namaProduct: serializer.fromJson<String>(json['namaProduct']),
      categoryId: serializer.fromJson<int?>(json['categoryId']),
      categoryName: serializer.fromJson<String?>(json['categoryName']),
      satuan: serializer.fromJson<String>(json['satuan']),
      foto: serializer.fromJson<String?>(json['foto']),
      harga: serializer.fromJson<double>(json['harga']),
      varian: serializer.fromJson<String?>(json['varian']),
      stok: serializer.fromJson<double>(json['stok']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sku': serializer.toJson<String?>(sku),
      'namaProduct': serializer.toJson<String>(namaProduct),
      'categoryId': serializer.toJson<int?>(categoryId),
      'categoryName': serializer.toJson<String?>(categoryName),
      'satuan': serializer.toJson<String>(satuan),
      'foto': serializer.toJson<String?>(foto),
      'harga': serializer.toJson<double>(harga),
      'varian': serializer.toJson<String?>(varian),
      'stok': serializer.toJson<double>(stok),
      'isActive': serializer.toJson<bool>(isActive),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  LocalProduct copyWith({
    int? id,
    Value<String?> sku = const Value.absent(),
    String? namaProduct,
    Value<int?> categoryId = const Value.absent(),
    Value<String?> categoryName = const Value.absent(),
    String? satuan,
    Value<String?> foto = const Value.absent(),
    double? harga,
    Value<String?> varian = const Value.absent(),
    double? stok,
    bool? isActive,
    DateTime? updatedAt,
  }) => LocalProduct(
    id: id ?? this.id,
    sku: sku.present ? sku.value : this.sku,
    namaProduct: namaProduct ?? this.namaProduct,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    categoryName: categoryName.present ? categoryName.value : this.categoryName,
    satuan: satuan ?? this.satuan,
    foto: foto.present ? foto.value : this.foto,
    harga: harga ?? this.harga,
    varian: varian.present ? varian.value : this.varian,
    stok: stok ?? this.stok,
    isActive: isActive ?? this.isActive,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  LocalProduct copyWithCompanion(LocalProductsCompanion data) {
    return LocalProduct(
      id: data.id.present ? data.id.value : this.id,
      sku: data.sku.present ? data.sku.value : this.sku,
      namaProduct: data.namaProduct.present
          ? data.namaProduct.value
          : this.namaProduct,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      categoryName: data.categoryName.present
          ? data.categoryName.value
          : this.categoryName,
      satuan: data.satuan.present ? data.satuan.value : this.satuan,
      foto: data.foto.present ? data.foto.value : this.foto,
      harga: data.harga.present ? data.harga.value : this.harga,
      varian: data.varian.present ? data.varian.value : this.varian,
      stok: data.stok.present ? data.stok.value : this.stok,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalProduct(')
          ..write('id: $id, ')
          ..write('sku: $sku, ')
          ..write('namaProduct: $namaProduct, ')
          ..write('categoryId: $categoryId, ')
          ..write('categoryName: $categoryName, ')
          ..write('satuan: $satuan, ')
          ..write('foto: $foto, ')
          ..write('harga: $harga, ')
          ..write('varian: $varian, ')
          ..write('stok: $stok, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sku,
    namaProduct,
    categoryId,
    categoryName,
    satuan,
    foto,
    harga,
    varian,
    stok,
    isActive,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalProduct &&
          other.id == this.id &&
          other.sku == this.sku &&
          other.namaProduct == this.namaProduct &&
          other.categoryId == this.categoryId &&
          other.categoryName == this.categoryName &&
          other.satuan == this.satuan &&
          other.foto == this.foto &&
          other.harga == this.harga &&
          other.varian == this.varian &&
          other.stok == this.stok &&
          other.isActive == this.isActive &&
          other.updatedAt == this.updatedAt);
}

class LocalProductsCompanion extends UpdateCompanion<LocalProduct> {
  final Value<int> id;
  final Value<String?> sku;
  final Value<String> namaProduct;
  final Value<int?> categoryId;
  final Value<String?> categoryName;
  final Value<String> satuan;
  final Value<String?> foto;
  final Value<double> harga;
  final Value<String?> varian;
  final Value<double> stok;
  final Value<bool> isActive;
  final Value<DateTime> updatedAt;
  const LocalProductsCompanion({
    this.id = const Value.absent(),
    this.sku = const Value.absent(),
    this.namaProduct = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.categoryName = const Value.absent(),
    this.satuan = const Value.absent(),
    this.foto = const Value.absent(),
    this.harga = const Value.absent(),
    this.varian = const Value.absent(),
    this.stok = const Value.absent(),
    this.isActive = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  LocalProductsCompanion.insert({
    this.id = const Value.absent(),
    this.sku = const Value.absent(),
    required String namaProduct,
    this.categoryId = const Value.absent(),
    this.categoryName = const Value.absent(),
    this.satuan = const Value.absent(),
    this.foto = const Value.absent(),
    this.harga = const Value.absent(),
    this.varian = const Value.absent(),
    this.stok = const Value.absent(),
    this.isActive = const Value.absent(),
    this.updatedAt = const Value.absent(),
  }) : namaProduct = Value(namaProduct);
  static Insertable<LocalProduct> custom({
    Expression<int>? id,
    Expression<String>? sku,
    Expression<String>? namaProduct,
    Expression<int>? categoryId,
    Expression<String>? categoryName,
    Expression<String>? satuan,
    Expression<String>? foto,
    Expression<double>? harga,
    Expression<String>? varian,
    Expression<double>? stok,
    Expression<bool>? isActive,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sku != null) 'sku': sku,
      if (namaProduct != null) 'nama_product': namaProduct,
      if (categoryId != null) 'category_id': categoryId,
      if (categoryName != null) 'category_name': categoryName,
      if (satuan != null) 'satuan': satuan,
      if (foto != null) 'foto': foto,
      if (harga != null) 'harga': harga,
      if (varian != null) 'varian': varian,
      if (stok != null) 'stok': stok,
      if (isActive != null) 'is_active': isActive,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  LocalProductsCompanion copyWith({
    Value<int>? id,
    Value<String?>? sku,
    Value<String>? namaProduct,
    Value<int?>? categoryId,
    Value<String?>? categoryName,
    Value<String>? satuan,
    Value<String?>? foto,
    Value<double>? harga,
    Value<String?>? varian,
    Value<double>? stok,
    Value<bool>? isActive,
    Value<DateTime>? updatedAt,
  }) {
    return LocalProductsCompanion(
      id: id ?? this.id,
      sku: sku ?? this.sku,
      namaProduct: namaProduct ?? this.namaProduct,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      satuan: satuan ?? this.satuan,
      foto: foto ?? this.foto,
      harga: harga ?? this.harga,
      varian: varian ?? this.varian,
      stok: stok ?? this.stok,
      isActive: isActive ?? this.isActive,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sku.present) {
      map['sku'] = Variable<String>(sku.value);
    }
    if (namaProduct.present) {
      map['nama_product'] = Variable<String>(namaProduct.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (categoryName.present) {
      map['category_name'] = Variable<String>(categoryName.value);
    }
    if (satuan.present) {
      map['satuan'] = Variable<String>(satuan.value);
    }
    if (foto.present) {
      map['foto'] = Variable<String>(foto.value);
    }
    if (harga.present) {
      map['harga'] = Variable<double>(harga.value);
    }
    if (varian.present) {
      map['varian'] = Variable<String>(varian.value);
    }
    if (stok.present) {
      map['stok'] = Variable<double>(stok.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalProductsCompanion(')
          ..write('id: $id, ')
          ..write('sku: $sku, ')
          ..write('namaProduct: $namaProduct, ')
          ..write('categoryId: $categoryId, ')
          ..write('categoryName: $categoryName, ')
          ..write('satuan: $satuan, ')
          ..write('foto: $foto, ')
          ..write('harga: $harga, ')
          ..write('varian: $varian, ')
          ..write('stok: $stok, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $LocalCategoriesTable extends LocalCategories
    with TableInfo<$LocalCategoriesTable, LocalCategory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('product'),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, type];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalCategory> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalCategory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalCategory(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
    );
  }

  @override
  $LocalCategoriesTable createAlias(String alias) {
    return $LocalCategoriesTable(attachedDatabase, alias);
  }
}

class LocalCategory extends DataClass implements Insertable<LocalCategory> {
  final int id;
  final String name;
  final String type;
  const LocalCategory({
    required this.id,
    required this.name,
    required this.type,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['type'] = Variable<String>(type);
    return map;
  }

  LocalCategoriesCompanion toCompanion(bool nullToAbsent) {
    return LocalCategoriesCompanion(
      id: Value(id),
      name: Value(name),
      type: Value(type),
    );
  }

  factory LocalCategory.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalCategory(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String>(json['type']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(type),
    };
  }

  LocalCategory copyWith({int? id, String? name, String? type}) =>
      LocalCategory(
        id: id ?? this.id,
        name: name ?? this.name,
        type: type ?? this.type,
      );
  LocalCategory copyWithCompanion(LocalCategoriesCompanion data) {
    return LocalCategory(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalCategory(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, type);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalCategory &&
          other.id == this.id &&
          other.name == this.name &&
          other.type == this.type);
}

class LocalCategoriesCompanion extends UpdateCompanion<LocalCategory> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> type;
  const LocalCategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
  });
  LocalCategoriesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.type = const Value.absent(),
  }) : name = Value(name);
  static Insertable<LocalCategory> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? type,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
    });
  }

  LocalCategoriesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? type,
  }) {
    return LocalCategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalCategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type')
          ..write(')'))
        .toString();
  }
}

class $LocalOrdersTable extends LocalOrders
    with TableInfo<$LocalOrdersTable, LocalOrder> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalOrdersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _clientUuidMeta = const VerificationMeta(
    'clientUuid',
  );
  @override
  late final GeneratedColumn<String> clientUuid = GeneratedColumn<String>(
    'client_uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _orderNoMeta = const VerificationMeta(
    'orderNo',
  );
  @override
  late final GeneratedColumn<String> orderNo = GeneratedColumn<String>(
    'order_no',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _outletCodeMeta = const VerificationMeta(
    'outletCode',
  );
  @override
  late final GeneratedColumn<String> outletCode = GeneratedColumn<String>(
    'outlet_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceCodeMeta = const VerificationMeta(
    'deviceCode',
  );
  @override
  late final GeneratedColumn<String> deviceCode = GeneratedColumn<String>(
    'device_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tglOrderMeta = const VerificationMeta(
    'tglOrder',
  );
  @override
  late final GeneratedColumn<DateTime> tglOrder = GeneratedColumn<DateTime>(
    'tgl_order',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _subTotalMeta = const VerificationMeta(
    'subTotal',
  );
  @override
  late final GeneratedColumn<double> subTotal = GeneratedColumn<double>(
    'sub_total',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _discountMeta = const VerificationMeta(
    'discount',
  );
  @override
  late final GeneratedColumn<double> discount = GeneratedColumn<double>(
    'discount',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _discountPctMeta = const VerificationMeta(
    'discountPct',
  );
  @override
  late final GeneratedColumn<int> discountPct = GeneratedColumn<int>(
    'discount_pct',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _vatMeta = const VerificationMeta('vat');
  @override
  late final GeneratedColumn<double> vat = GeneratedColumn<double>(
    'vat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _totalMeta = const VerificationMeta('total');
  @override
  late final GeneratedColumn<double> total = GeneratedColumn<double>(
    'total',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _pembayaranViaMeta = const VerificationMeta(
    'pembayaranVia',
  );
  @override
  late final GeneratedColumn<String> pembayaranVia = GeneratedColumn<String>(
    'pembayaran_via',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Tunai'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<int> status = GeneratedColumn<int>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(2),
  );
  static const VerificationMeta _jumlahItemMeta = const VerificationMeta(
    'jumlahItem',
  );
  @override
  late final GeneratedColumn<int> jumlahItem = GeneratedColumn<int>(
    'jumlah_item',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _queueNumberMeta = const VerificationMeta(
    'queueNumber',
  );
  @override
  late final GeneratedColumn<int> queueNumber = GeneratedColumn<int>(
    'queue_number',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _customerNameMeta = const VerificationMeta(
    'customerName',
  );
  @override
  late final GeneratedColumn<String> customerName = GeneratedColumn<String>(
    'customer_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncStatusMeta = const VerificationMeta(
    'syncStatus',
  );
  @override
  late final GeneratedColumn<int> syncStatus = GeneratedColumn<int>(
    'sync_status',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    clientUuid,
    orderNo,
    outletCode,
    deviceCode,
    tglOrder,
    subTotal,
    discount,
    discountPct,
    vat,
    total,
    pembayaranVia,
    status,
    jumlahItem,
    queueNumber,
    customerName,
    syncStatus,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_orders';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalOrder> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('client_uuid')) {
      context.handle(
        _clientUuidMeta,
        clientUuid.isAcceptableOrUnknown(data['client_uuid']!, _clientUuidMeta),
      );
    } else if (isInserting) {
      context.missing(_clientUuidMeta);
    }
    if (data.containsKey('order_no')) {
      context.handle(
        _orderNoMeta,
        orderNo.isAcceptableOrUnknown(data['order_no']!, _orderNoMeta),
      );
    } else if (isInserting) {
      context.missing(_orderNoMeta);
    }
    if (data.containsKey('outlet_code')) {
      context.handle(
        _outletCodeMeta,
        outletCode.isAcceptableOrUnknown(data['outlet_code']!, _outletCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_outletCodeMeta);
    }
    if (data.containsKey('device_code')) {
      context.handle(
        _deviceCodeMeta,
        deviceCode.isAcceptableOrUnknown(data['device_code']!, _deviceCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceCodeMeta);
    }
    if (data.containsKey('tgl_order')) {
      context.handle(
        _tglOrderMeta,
        tglOrder.isAcceptableOrUnknown(data['tgl_order']!, _tglOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_tglOrderMeta);
    }
    if (data.containsKey('sub_total')) {
      context.handle(
        _subTotalMeta,
        subTotal.isAcceptableOrUnknown(data['sub_total']!, _subTotalMeta),
      );
    }
    if (data.containsKey('discount')) {
      context.handle(
        _discountMeta,
        discount.isAcceptableOrUnknown(data['discount']!, _discountMeta),
      );
    }
    if (data.containsKey('discount_pct')) {
      context.handle(
        _discountPctMeta,
        discountPct.isAcceptableOrUnknown(
          data['discount_pct']!,
          _discountPctMeta,
        ),
      );
    }
    if (data.containsKey('vat')) {
      context.handle(
        _vatMeta,
        vat.isAcceptableOrUnknown(data['vat']!, _vatMeta),
      );
    }
    if (data.containsKey('total')) {
      context.handle(
        _totalMeta,
        total.isAcceptableOrUnknown(data['total']!, _totalMeta),
      );
    }
    if (data.containsKey('pembayaran_via')) {
      context.handle(
        _pembayaranViaMeta,
        pembayaranVia.isAcceptableOrUnknown(
          data['pembayaran_via']!,
          _pembayaranViaMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('jumlah_item')) {
      context.handle(
        _jumlahItemMeta,
        jumlahItem.isAcceptableOrUnknown(data['jumlah_item']!, _jumlahItemMeta),
      );
    }
    if (data.containsKey('queue_number')) {
      context.handle(
        _queueNumberMeta,
        queueNumber.isAcceptableOrUnknown(
          data['queue_number']!,
          _queueNumberMeta,
        ),
      );
    }
    if (data.containsKey('customer_name')) {
      context.handle(
        _customerNameMeta,
        customerName.isAcceptableOrUnknown(
          data['customer_name']!,
          _customerNameMeta,
        ),
      );
    }
    if (data.containsKey('sync_status')) {
      context.handle(
        _syncStatusMeta,
        syncStatus.isAcceptableOrUnknown(data['sync_status']!, _syncStatusMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalOrder map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalOrder(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      clientUuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_uuid'],
      )!,
      orderNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}order_no'],
      )!,
      outletCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outlet_code'],
      )!,
      deviceCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_code'],
      )!,
      tglOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}tgl_order'],
      )!,
      subTotal: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sub_total'],
      )!,
      discount: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}discount'],
      )!,
      discountPct: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}discount_pct'],
      )!,
      vat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}vat'],
      )!,
      total: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}total'],
      )!,
      pembayaranVia: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pembayaran_via'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}status'],
      )!,
      jumlahItem: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}jumlah_item'],
      )!,
      queueNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}queue_number'],
      ),
      customerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_name'],
      ),
      syncStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $LocalOrdersTable createAlias(String alias) {
    return $LocalOrdersTable(attachedDatabase, alias);
  }
}

class LocalOrder extends DataClass implements Insertable<LocalOrder> {
  final int id;
  final String clientUuid;
  final String orderNo;
  final String outletCode;
  final String deviceCode;
  final DateTime tglOrder;
  final double subTotal;
  final double discount;
  final int discountPct;
  final double vat;
  final double total;
  final String pembayaranVia;
  final int status;
  final int jumlahItem;
  final int? queueNumber;
  final String? customerName;
  final int syncStatus;
  final DateTime createdAt;
  const LocalOrder({
    required this.id,
    required this.clientUuid,
    required this.orderNo,
    required this.outletCode,
    required this.deviceCode,
    required this.tglOrder,
    required this.subTotal,
    required this.discount,
    required this.discountPct,
    required this.vat,
    required this.total,
    required this.pembayaranVia,
    required this.status,
    required this.jumlahItem,
    this.queueNumber,
    this.customerName,
    required this.syncStatus,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['client_uuid'] = Variable<String>(clientUuid);
    map['order_no'] = Variable<String>(orderNo);
    map['outlet_code'] = Variable<String>(outletCode);
    map['device_code'] = Variable<String>(deviceCode);
    map['tgl_order'] = Variable<DateTime>(tglOrder);
    map['sub_total'] = Variable<double>(subTotal);
    map['discount'] = Variable<double>(discount);
    map['discount_pct'] = Variable<int>(discountPct);
    map['vat'] = Variable<double>(vat);
    map['total'] = Variable<double>(total);
    map['pembayaran_via'] = Variable<String>(pembayaranVia);
    map['status'] = Variable<int>(status);
    map['jumlah_item'] = Variable<int>(jumlahItem);
    if (!nullToAbsent || queueNumber != null) {
      map['queue_number'] = Variable<int>(queueNumber);
    }
    if (!nullToAbsent || customerName != null) {
      map['customer_name'] = Variable<String>(customerName);
    }
    map['sync_status'] = Variable<int>(syncStatus);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  LocalOrdersCompanion toCompanion(bool nullToAbsent) {
    return LocalOrdersCompanion(
      id: Value(id),
      clientUuid: Value(clientUuid),
      orderNo: Value(orderNo),
      outletCode: Value(outletCode),
      deviceCode: Value(deviceCode),
      tglOrder: Value(tglOrder),
      subTotal: Value(subTotal),
      discount: Value(discount),
      discountPct: Value(discountPct),
      vat: Value(vat),
      total: Value(total),
      pembayaranVia: Value(pembayaranVia),
      status: Value(status),
      jumlahItem: Value(jumlahItem),
      queueNumber: queueNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(queueNumber),
      customerName: customerName == null && nullToAbsent
          ? const Value.absent()
          : Value(customerName),
      syncStatus: Value(syncStatus),
      createdAt: Value(createdAt),
    );
  }

  factory LocalOrder.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalOrder(
      id: serializer.fromJson<int>(json['id']),
      clientUuid: serializer.fromJson<String>(json['clientUuid']),
      orderNo: serializer.fromJson<String>(json['orderNo']),
      outletCode: serializer.fromJson<String>(json['outletCode']),
      deviceCode: serializer.fromJson<String>(json['deviceCode']),
      tglOrder: serializer.fromJson<DateTime>(json['tglOrder']),
      subTotal: serializer.fromJson<double>(json['subTotal']),
      discount: serializer.fromJson<double>(json['discount']),
      discountPct: serializer.fromJson<int>(json['discountPct']),
      vat: serializer.fromJson<double>(json['vat']),
      total: serializer.fromJson<double>(json['total']),
      pembayaranVia: serializer.fromJson<String>(json['pembayaranVia']),
      status: serializer.fromJson<int>(json['status']),
      jumlahItem: serializer.fromJson<int>(json['jumlahItem']),
      queueNumber: serializer.fromJson<int?>(json['queueNumber']),
      customerName: serializer.fromJson<String?>(json['customerName']),
      syncStatus: serializer.fromJson<int>(json['syncStatus']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'clientUuid': serializer.toJson<String>(clientUuid),
      'orderNo': serializer.toJson<String>(orderNo),
      'outletCode': serializer.toJson<String>(outletCode),
      'deviceCode': serializer.toJson<String>(deviceCode),
      'tglOrder': serializer.toJson<DateTime>(tglOrder),
      'subTotal': serializer.toJson<double>(subTotal),
      'discount': serializer.toJson<double>(discount),
      'discountPct': serializer.toJson<int>(discountPct),
      'vat': serializer.toJson<double>(vat),
      'total': serializer.toJson<double>(total),
      'pembayaranVia': serializer.toJson<String>(pembayaranVia),
      'status': serializer.toJson<int>(status),
      'jumlahItem': serializer.toJson<int>(jumlahItem),
      'queueNumber': serializer.toJson<int?>(queueNumber),
      'customerName': serializer.toJson<String?>(customerName),
      'syncStatus': serializer.toJson<int>(syncStatus),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  LocalOrder copyWith({
    int? id,
    String? clientUuid,
    String? orderNo,
    String? outletCode,
    String? deviceCode,
    DateTime? tglOrder,
    double? subTotal,
    double? discount,
    int? discountPct,
    double? vat,
    double? total,
    String? pembayaranVia,
    int? status,
    int? jumlahItem,
    Value<int?> queueNumber = const Value.absent(),
    Value<String?> customerName = const Value.absent(),
    int? syncStatus,
    DateTime? createdAt,
  }) => LocalOrder(
    id: id ?? this.id,
    clientUuid: clientUuid ?? this.clientUuid,
    orderNo: orderNo ?? this.orderNo,
    outletCode: outletCode ?? this.outletCode,
    deviceCode: deviceCode ?? this.deviceCode,
    tglOrder: tglOrder ?? this.tglOrder,
    subTotal: subTotal ?? this.subTotal,
    discount: discount ?? this.discount,
    discountPct: discountPct ?? this.discountPct,
    vat: vat ?? this.vat,
    total: total ?? this.total,
    pembayaranVia: pembayaranVia ?? this.pembayaranVia,
    status: status ?? this.status,
    jumlahItem: jumlahItem ?? this.jumlahItem,
    queueNumber: queueNumber.present ? queueNumber.value : this.queueNumber,
    customerName: customerName.present ? customerName.value : this.customerName,
    syncStatus: syncStatus ?? this.syncStatus,
    createdAt: createdAt ?? this.createdAt,
  );
  LocalOrder copyWithCompanion(LocalOrdersCompanion data) {
    return LocalOrder(
      id: data.id.present ? data.id.value : this.id,
      clientUuid: data.clientUuid.present
          ? data.clientUuid.value
          : this.clientUuid,
      orderNo: data.orderNo.present ? data.orderNo.value : this.orderNo,
      outletCode: data.outletCode.present
          ? data.outletCode.value
          : this.outletCode,
      deviceCode: data.deviceCode.present
          ? data.deviceCode.value
          : this.deviceCode,
      tglOrder: data.tglOrder.present ? data.tglOrder.value : this.tglOrder,
      subTotal: data.subTotal.present ? data.subTotal.value : this.subTotal,
      discount: data.discount.present ? data.discount.value : this.discount,
      discountPct: data.discountPct.present
          ? data.discountPct.value
          : this.discountPct,
      vat: data.vat.present ? data.vat.value : this.vat,
      total: data.total.present ? data.total.value : this.total,
      pembayaranVia: data.pembayaranVia.present
          ? data.pembayaranVia.value
          : this.pembayaranVia,
      status: data.status.present ? data.status.value : this.status,
      jumlahItem: data.jumlahItem.present
          ? data.jumlahItem.value
          : this.jumlahItem,
      queueNumber: data.queueNumber.present
          ? data.queueNumber.value
          : this.queueNumber,
      customerName: data.customerName.present
          ? data.customerName.value
          : this.customerName,
      syncStatus: data.syncStatus.present
          ? data.syncStatus.value
          : this.syncStatus,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalOrder(')
          ..write('id: $id, ')
          ..write('clientUuid: $clientUuid, ')
          ..write('orderNo: $orderNo, ')
          ..write('outletCode: $outletCode, ')
          ..write('deviceCode: $deviceCode, ')
          ..write('tglOrder: $tglOrder, ')
          ..write('subTotal: $subTotal, ')
          ..write('discount: $discount, ')
          ..write('discountPct: $discountPct, ')
          ..write('vat: $vat, ')
          ..write('total: $total, ')
          ..write('pembayaranVia: $pembayaranVia, ')
          ..write('status: $status, ')
          ..write('jumlahItem: $jumlahItem, ')
          ..write('queueNumber: $queueNumber, ')
          ..write('customerName: $customerName, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    clientUuid,
    orderNo,
    outletCode,
    deviceCode,
    tglOrder,
    subTotal,
    discount,
    discountPct,
    vat,
    total,
    pembayaranVia,
    status,
    jumlahItem,
    queueNumber,
    customerName,
    syncStatus,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalOrder &&
          other.id == this.id &&
          other.clientUuid == this.clientUuid &&
          other.orderNo == this.orderNo &&
          other.outletCode == this.outletCode &&
          other.deviceCode == this.deviceCode &&
          other.tglOrder == this.tglOrder &&
          other.subTotal == this.subTotal &&
          other.discount == this.discount &&
          other.discountPct == this.discountPct &&
          other.vat == this.vat &&
          other.total == this.total &&
          other.pembayaranVia == this.pembayaranVia &&
          other.status == this.status &&
          other.jumlahItem == this.jumlahItem &&
          other.queueNumber == this.queueNumber &&
          other.customerName == this.customerName &&
          other.syncStatus == this.syncStatus &&
          other.createdAt == this.createdAt);
}

class LocalOrdersCompanion extends UpdateCompanion<LocalOrder> {
  final Value<int> id;
  final Value<String> clientUuid;
  final Value<String> orderNo;
  final Value<String> outletCode;
  final Value<String> deviceCode;
  final Value<DateTime> tglOrder;
  final Value<double> subTotal;
  final Value<double> discount;
  final Value<int> discountPct;
  final Value<double> vat;
  final Value<double> total;
  final Value<String> pembayaranVia;
  final Value<int> status;
  final Value<int> jumlahItem;
  final Value<int?> queueNumber;
  final Value<String?> customerName;
  final Value<int> syncStatus;
  final Value<DateTime> createdAt;
  const LocalOrdersCompanion({
    this.id = const Value.absent(),
    this.clientUuid = const Value.absent(),
    this.orderNo = const Value.absent(),
    this.outletCode = const Value.absent(),
    this.deviceCode = const Value.absent(),
    this.tglOrder = const Value.absent(),
    this.subTotal = const Value.absent(),
    this.discount = const Value.absent(),
    this.discountPct = const Value.absent(),
    this.vat = const Value.absent(),
    this.total = const Value.absent(),
    this.pembayaranVia = const Value.absent(),
    this.status = const Value.absent(),
    this.jumlahItem = const Value.absent(),
    this.queueNumber = const Value.absent(),
    this.customerName = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  LocalOrdersCompanion.insert({
    this.id = const Value.absent(),
    required String clientUuid,
    required String orderNo,
    required String outletCode,
    required String deviceCode,
    required DateTime tglOrder,
    this.subTotal = const Value.absent(),
    this.discount = const Value.absent(),
    this.discountPct = const Value.absent(),
    this.vat = const Value.absent(),
    this.total = const Value.absent(),
    this.pembayaranVia = const Value.absent(),
    this.status = const Value.absent(),
    this.jumlahItem = const Value.absent(),
    this.queueNumber = const Value.absent(),
    this.customerName = const Value.absent(),
    this.syncStatus = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : clientUuid = Value(clientUuid),
       orderNo = Value(orderNo),
       outletCode = Value(outletCode),
       deviceCode = Value(deviceCode),
       tglOrder = Value(tglOrder);
  static Insertable<LocalOrder> custom({
    Expression<int>? id,
    Expression<String>? clientUuid,
    Expression<String>? orderNo,
    Expression<String>? outletCode,
    Expression<String>? deviceCode,
    Expression<DateTime>? tglOrder,
    Expression<double>? subTotal,
    Expression<double>? discount,
    Expression<int>? discountPct,
    Expression<double>? vat,
    Expression<double>? total,
    Expression<String>? pembayaranVia,
    Expression<int>? status,
    Expression<int>? jumlahItem,
    Expression<int>? queueNumber,
    Expression<String>? customerName,
    Expression<int>? syncStatus,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (clientUuid != null) 'client_uuid': clientUuid,
      if (orderNo != null) 'order_no': orderNo,
      if (outletCode != null) 'outlet_code': outletCode,
      if (deviceCode != null) 'device_code': deviceCode,
      if (tglOrder != null) 'tgl_order': tglOrder,
      if (subTotal != null) 'sub_total': subTotal,
      if (discount != null) 'discount': discount,
      if (discountPct != null) 'discount_pct': discountPct,
      if (vat != null) 'vat': vat,
      if (total != null) 'total': total,
      if (pembayaranVia != null) 'pembayaran_via': pembayaranVia,
      if (status != null) 'status': status,
      if (jumlahItem != null) 'jumlah_item': jumlahItem,
      if (queueNumber != null) 'queue_number': queueNumber,
      if (customerName != null) 'customer_name': customerName,
      if (syncStatus != null) 'sync_status': syncStatus,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  LocalOrdersCompanion copyWith({
    Value<int>? id,
    Value<String>? clientUuid,
    Value<String>? orderNo,
    Value<String>? outletCode,
    Value<String>? deviceCode,
    Value<DateTime>? tglOrder,
    Value<double>? subTotal,
    Value<double>? discount,
    Value<int>? discountPct,
    Value<double>? vat,
    Value<double>? total,
    Value<String>? pembayaranVia,
    Value<int>? status,
    Value<int>? jumlahItem,
    Value<int?>? queueNumber,
    Value<String?>? customerName,
    Value<int>? syncStatus,
    Value<DateTime>? createdAt,
  }) {
    return LocalOrdersCompanion(
      id: id ?? this.id,
      clientUuid: clientUuid ?? this.clientUuid,
      orderNo: orderNo ?? this.orderNo,
      outletCode: outletCode ?? this.outletCode,
      deviceCode: deviceCode ?? this.deviceCode,
      tglOrder: tglOrder ?? this.tglOrder,
      subTotal: subTotal ?? this.subTotal,
      discount: discount ?? this.discount,
      discountPct: discountPct ?? this.discountPct,
      vat: vat ?? this.vat,
      total: total ?? this.total,
      pembayaranVia: pembayaranVia ?? this.pembayaranVia,
      status: status ?? this.status,
      jumlahItem: jumlahItem ?? this.jumlahItem,
      queueNumber: queueNumber ?? this.queueNumber,
      customerName: customerName ?? this.customerName,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (clientUuid.present) {
      map['client_uuid'] = Variable<String>(clientUuid.value);
    }
    if (orderNo.present) {
      map['order_no'] = Variable<String>(orderNo.value);
    }
    if (outletCode.present) {
      map['outlet_code'] = Variable<String>(outletCode.value);
    }
    if (deviceCode.present) {
      map['device_code'] = Variable<String>(deviceCode.value);
    }
    if (tglOrder.present) {
      map['tgl_order'] = Variable<DateTime>(tglOrder.value);
    }
    if (subTotal.present) {
      map['sub_total'] = Variable<double>(subTotal.value);
    }
    if (discount.present) {
      map['discount'] = Variable<double>(discount.value);
    }
    if (discountPct.present) {
      map['discount_pct'] = Variable<int>(discountPct.value);
    }
    if (vat.present) {
      map['vat'] = Variable<double>(vat.value);
    }
    if (total.present) {
      map['total'] = Variable<double>(total.value);
    }
    if (pembayaranVia.present) {
      map['pembayaran_via'] = Variable<String>(pembayaranVia.value);
    }
    if (status.present) {
      map['status'] = Variable<int>(status.value);
    }
    if (jumlahItem.present) {
      map['jumlah_item'] = Variable<int>(jumlahItem.value);
    }
    if (queueNumber.present) {
      map['queue_number'] = Variable<int>(queueNumber.value);
    }
    if (customerName.present) {
      map['customer_name'] = Variable<String>(customerName.value);
    }
    if (syncStatus.present) {
      map['sync_status'] = Variable<int>(syncStatus.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalOrdersCompanion(')
          ..write('id: $id, ')
          ..write('clientUuid: $clientUuid, ')
          ..write('orderNo: $orderNo, ')
          ..write('outletCode: $outletCode, ')
          ..write('deviceCode: $deviceCode, ')
          ..write('tglOrder: $tglOrder, ')
          ..write('subTotal: $subTotal, ')
          ..write('discount: $discount, ')
          ..write('discountPct: $discountPct, ')
          ..write('vat: $vat, ')
          ..write('total: $total, ')
          ..write('pembayaranVia: $pembayaranVia, ')
          ..write('status: $status, ')
          ..write('jumlahItem: $jumlahItem, ')
          ..write('queueNumber: $queueNumber, ')
          ..write('customerName: $customerName, ')
          ..write('syncStatus: $syncStatus, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $LocalOrderDetailsTable extends LocalOrderDetails
    with TableInfo<$LocalOrderDetailsTable, LocalOrderDetail> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalOrderDetailsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _orderIdMeta = const VerificationMeta(
    'orderId',
  );
  @override
  late final GeneratedColumn<int> orderId = GeneratedColumn<int>(
    'order_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES local_orders (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  @override
  late final GeneratedColumn<int> productId = GeneratedColumn<int>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _namaProductMeta = const VerificationMeta(
    'namaProduct',
  );
  @override
  late final GeneratedColumn<String> namaProduct = GeneratedColumn<String>(
    'nama_product',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _qtyMeta = const VerificationMeta('qty');
  @override
  late final GeneratedColumn<int> qty = GeneratedColumn<int>(
    'qty',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _hargaMeta = const VerificationMeta('harga');
  @override
  late final GeneratedColumn<double> harga = GeneratedColumn<double>(
    'harga',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _subTotalMeta = const VerificationMeta(
    'subTotal',
  );
  @override
  late final GeneratedColumn<double> subTotal = GeneratedColumn<double>(
    'sub_total',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _totalDetailsMeta = const VerificationMeta(
    'totalDetails',
  );
  @override
  late final GeneratedColumn<double> totalDetails = GeneratedColumn<double>(
    'total_details',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    orderId,
    productId,
    namaProduct,
    qty,
    harga,
    subTotal,
    totalDetails,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_order_details';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalOrderDetail> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('order_id')) {
      context.handle(
        _orderIdMeta,
        orderId.isAcceptableOrUnknown(data['order_id']!, _orderIdMeta),
      );
    } else if (isInserting) {
      context.missing(_orderIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    }
    if (data.containsKey('nama_product')) {
      context.handle(
        _namaProductMeta,
        namaProduct.isAcceptableOrUnknown(
          data['nama_product']!,
          _namaProductMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_namaProductMeta);
    }
    if (data.containsKey('qty')) {
      context.handle(
        _qtyMeta,
        qty.isAcceptableOrUnknown(data['qty']!, _qtyMeta),
      );
    }
    if (data.containsKey('harga')) {
      context.handle(
        _hargaMeta,
        harga.isAcceptableOrUnknown(data['harga']!, _hargaMeta),
      );
    }
    if (data.containsKey('sub_total')) {
      context.handle(
        _subTotalMeta,
        subTotal.isAcceptableOrUnknown(data['sub_total']!, _subTotalMeta),
      );
    }
    if (data.containsKey('total_details')) {
      context.handle(
        _totalDetailsMeta,
        totalDetails.isAcceptableOrUnknown(
          data['total_details']!,
          _totalDetailsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalOrderDetail map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalOrderDetail(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      orderId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}order_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}product_id'],
      )!,
      namaProduct: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nama_product'],
      )!,
      qty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}qty'],
      )!,
      harga: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}harga'],
      )!,
      subTotal: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}sub_total'],
      )!,
      totalDetails: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}total_details'],
      )!,
    );
  }

  @override
  $LocalOrderDetailsTable createAlias(String alias) {
    return $LocalOrderDetailsTable(attachedDatabase, alias);
  }
}

class LocalOrderDetail extends DataClass
    implements Insertable<LocalOrderDetail> {
  final int id;
  final int orderId;
  final int productId;
  final String namaProduct;
  final int qty;
  final double harga;
  final double subTotal;
  final double totalDetails;
  const LocalOrderDetail({
    required this.id,
    required this.orderId,
    required this.productId,
    required this.namaProduct,
    required this.qty,
    required this.harga,
    required this.subTotal,
    required this.totalDetails,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['order_id'] = Variable<int>(orderId);
    map['product_id'] = Variable<int>(productId);
    map['nama_product'] = Variable<String>(namaProduct);
    map['qty'] = Variable<int>(qty);
    map['harga'] = Variable<double>(harga);
    map['sub_total'] = Variable<double>(subTotal);
    map['total_details'] = Variable<double>(totalDetails);
    return map;
  }

  LocalOrderDetailsCompanion toCompanion(bool nullToAbsent) {
    return LocalOrderDetailsCompanion(
      id: Value(id),
      orderId: Value(orderId),
      productId: Value(productId),
      namaProduct: Value(namaProduct),
      qty: Value(qty),
      harga: Value(harga),
      subTotal: Value(subTotal),
      totalDetails: Value(totalDetails),
    );
  }

  factory LocalOrderDetail.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalOrderDetail(
      id: serializer.fromJson<int>(json['id']),
      orderId: serializer.fromJson<int>(json['orderId']),
      productId: serializer.fromJson<int>(json['productId']),
      namaProduct: serializer.fromJson<String>(json['namaProduct']),
      qty: serializer.fromJson<int>(json['qty']),
      harga: serializer.fromJson<double>(json['harga']),
      subTotal: serializer.fromJson<double>(json['subTotal']),
      totalDetails: serializer.fromJson<double>(json['totalDetails']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'orderId': serializer.toJson<int>(orderId),
      'productId': serializer.toJson<int>(productId),
      'namaProduct': serializer.toJson<String>(namaProduct),
      'qty': serializer.toJson<int>(qty),
      'harga': serializer.toJson<double>(harga),
      'subTotal': serializer.toJson<double>(subTotal),
      'totalDetails': serializer.toJson<double>(totalDetails),
    };
  }

  LocalOrderDetail copyWith({
    int? id,
    int? orderId,
    int? productId,
    String? namaProduct,
    int? qty,
    double? harga,
    double? subTotal,
    double? totalDetails,
  }) => LocalOrderDetail(
    id: id ?? this.id,
    orderId: orderId ?? this.orderId,
    productId: productId ?? this.productId,
    namaProduct: namaProduct ?? this.namaProduct,
    qty: qty ?? this.qty,
    harga: harga ?? this.harga,
    subTotal: subTotal ?? this.subTotal,
    totalDetails: totalDetails ?? this.totalDetails,
  );
  LocalOrderDetail copyWithCompanion(LocalOrderDetailsCompanion data) {
    return LocalOrderDetail(
      id: data.id.present ? data.id.value : this.id,
      orderId: data.orderId.present ? data.orderId.value : this.orderId,
      productId: data.productId.present ? data.productId.value : this.productId,
      namaProduct: data.namaProduct.present
          ? data.namaProduct.value
          : this.namaProduct,
      qty: data.qty.present ? data.qty.value : this.qty,
      harga: data.harga.present ? data.harga.value : this.harga,
      subTotal: data.subTotal.present ? data.subTotal.value : this.subTotal,
      totalDetails: data.totalDetails.present
          ? data.totalDetails.value
          : this.totalDetails,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalOrderDetail(')
          ..write('id: $id, ')
          ..write('orderId: $orderId, ')
          ..write('productId: $productId, ')
          ..write('namaProduct: $namaProduct, ')
          ..write('qty: $qty, ')
          ..write('harga: $harga, ')
          ..write('subTotal: $subTotal, ')
          ..write('totalDetails: $totalDetails')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    orderId,
    productId,
    namaProduct,
    qty,
    harga,
    subTotal,
    totalDetails,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalOrderDetail &&
          other.id == this.id &&
          other.orderId == this.orderId &&
          other.productId == this.productId &&
          other.namaProduct == this.namaProduct &&
          other.qty == this.qty &&
          other.harga == this.harga &&
          other.subTotal == this.subTotal &&
          other.totalDetails == this.totalDetails);
}

class LocalOrderDetailsCompanion extends UpdateCompanion<LocalOrderDetail> {
  final Value<int> id;
  final Value<int> orderId;
  final Value<int> productId;
  final Value<String> namaProduct;
  final Value<int> qty;
  final Value<double> harga;
  final Value<double> subTotal;
  final Value<double> totalDetails;
  const LocalOrderDetailsCompanion({
    this.id = const Value.absent(),
    this.orderId = const Value.absent(),
    this.productId = const Value.absent(),
    this.namaProduct = const Value.absent(),
    this.qty = const Value.absent(),
    this.harga = const Value.absent(),
    this.subTotal = const Value.absent(),
    this.totalDetails = const Value.absent(),
  });
  LocalOrderDetailsCompanion.insert({
    this.id = const Value.absent(),
    required int orderId,
    this.productId = const Value.absent(),
    required String namaProduct,
    this.qty = const Value.absent(),
    this.harga = const Value.absent(),
    this.subTotal = const Value.absent(),
    this.totalDetails = const Value.absent(),
  }) : orderId = Value(orderId),
       namaProduct = Value(namaProduct);
  static Insertable<LocalOrderDetail> custom({
    Expression<int>? id,
    Expression<int>? orderId,
    Expression<int>? productId,
    Expression<String>? namaProduct,
    Expression<int>? qty,
    Expression<double>? harga,
    Expression<double>? subTotal,
    Expression<double>? totalDetails,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (orderId != null) 'order_id': orderId,
      if (productId != null) 'product_id': productId,
      if (namaProduct != null) 'nama_product': namaProduct,
      if (qty != null) 'qty': qty,
      if (harga != null) 'harga': harga,
      if (subTotal != null) 'sub_total': subTotal,
      if (totalDetails != null) 'total_details': totalDetails,
    });
  }

  LocalOrderDetailsCompanion copyWith({
    Value<int>? id,
    Value<int>? orderId,
    Value<int>? productId,
    Value<String>? namaProduct,
    Value<int>? qty,
    Value<double>? harga,
    Value<double>? subTotal,
    Value<double>? totalDetails,
  }) {
    return LocalOrderDetailsCompanion(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      productId: productId ?? this.productId,
      namaProduct: namaProduct ?? this.namaProduct,
      qty: qty ?? this.qty,
      harga: harga ?? this.harga,
      subTotal: subTotal ?? this.subTotal,
      totalDetails: totalDetails ?? this.totalDetails,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (orderId.present) {
      map['order_id'] = Variable<int>(orderId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<int>(productId.value);
    }
    if (namaProduct.present) {
      map['nama_product'] = Variable<String>(namaProduct.value);
    }
    if (qty.present) {
      map['qty'] = Variable<int>(qty.value);
    }
    if (harga.present) {
      map['harga'] = Variable<double>(harga.value);
    }
    if (subTotal.present) {
      map['sub_total'] = Variable<double>(subTotal.value);
    }
    if (totalDetails.present) {
      map['total_details'] = Variable<double>(totalDetails.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalOrderDetailsCompanion(')
          ..write('id: $id, ')
          ..write('orderId: $orderId, ')
          ..write('productId: $productId, ')
          ..write('namaProduct: $namaProduct, ')
          ..write('qty: $qty, ')
          ..write('harga: $harga, ')
          ..write('subTotal: $subTotal, ')
          ..write('totalDetails: $totalDetails')
          ..write(')'))
        .toString();
  }
}

class $LocalSettingsTable extends LocalSettings
    with TableInfo<$LocalSettingsTable, LocalSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _featureKeyMeta = const VerificationMeta(
    'featureKey',
  );
  @override
  late final GeneratedColumn<String> featureKey = GeneratedColumn<String>(
    'feature_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isEnabledMeta = const VerificationMeta(
    'isEnabled',
  );
  @override
  late final GeneratedColumn<bool> isEnabled = GeneratedColumn<bool>(
    'is_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _feePerOrderMeta = const VerificationMeta(
    'feePerOrder',
  );
  @override
  late final GeneratedColumn<int> feePerOrder = GeneratedColumn<int>(
    'fee_per_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    featureKey,
    name,
    isEnabled,
    feePerOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('feature_key')) {
      context.handle(
        _featureKeyMeta,
        featureKey.isAcceptableOrUnknown(data['feature_key']!, _featureKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_featureKeyMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('is_enabled')) {
      context.handle(
        _isEnabledMeta,
        isEnabled.isAcceptableOrUnknown(data['is_enabled']!, _isEnabledMeta),
      );
    }
    if (data.containsKey('fee_per_order')) {
      context.handle(
        _feePerOrderMeta,
        feePerOrder.isAcceptableOrUnknown(
          data['fee_per_order']!,
          _feePerOrderMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {featureKey};
  @override
  LocalSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSetting(
      featureKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feature_key'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      isEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_enabled'],
      )!,
      feePerOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fee_per_order'],
      )!,
    );
  }

  @override
  $LocalSettingsTable createAlias(String alias) {
    return $LocalSettingsTable(attachedDatabase, alias);
  }
}

class LocalSetting extends DataClass implements Insertable<LocalSetting> {
  final String featureKey;
  final String name;
  final bool isEnabled;
  final int feePerOrder;
  const LocalSetting({
    required this.featureKey,
    required this.name,
    required this.isEnabled,
    required this.feePerOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['feature_key'] = Variable<String>(featureKey);
    map['name'] = Variable<String>(name);
    map['is_enabled'] = Variable<bool>(isEnabled);
    map['fee_per_order'] = Variable<int>(feePerOrder);
    return map;
  }

  LocalSettingsCompanion toCompanion(bool nullToAbsent) {
    return LocalSettingsCompanion(
      featureKey: Value(featureKey),
      name: Value(name),
      isEnabled: Value(isEnabled),
      feePerOrder: Value(feePerOrder),
    );
  }

  factory LocalSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSetting(
      featureKey: serializer.fromJson<String>(json['featureKey']),
      name: serializer.fromJson<String>(json['name']),
      isEnabled: serializer.fromJson<bool>(json['isEnabled']),
      feePerOrder: serializer.fromJson<int>(json['feePerOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'featureKey': serializer.toJson<String>(featureKey),
      'name': serializer.toJson<String>(name),
      'isEnabled': serializer.toJson<bool>(isEnabled),
      'feePerOrder': serializer.toJson<int>(feePerOrder),
    };
  }

  LocalSetting copyWith({
    String? featureKey,
    String? name,
    bool? isEnabled,
    int? feePerOrder,
  }) => LocalSetting(
    featureKey: featureKey ?? this.featureKey,
    name: name ?? this.name,
    isEnabled: isEnabled ?? this.isEnabled,
    feePerOrder: feePerOrder ?? this.feePerOrder,
  );
  LocalSetting copyWithCompanion(LocalSettingsCompanion data) {
    return LocalSetting(
      featureKey: data.featureKey.present
          ? data.featureKey.value
          : this.featureKey,
      name: data.name.present ? data.name.value : this.name,
      isEnabled: data.isEnabled.present ? data.isEnabled.value : this.isEnabled,
      feePerOrder: data.feePerOrder.present
          ? data.feePerOrder.value
          : this.feePerOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSetting(')
          ..write('featureKey: $featureKey, ')
          ..write('name: $name, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('feePerOrder: $feePerOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(featureKey, name, isEnabled, feePerOrder);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSetting &&
          other.featureKey == this.featureKey &&
          other.name == this.name &&
          other.isEnabled == this.isEnabled &&
          other.feePerOrder == this.feePerOrder);
}

class LocalSettingsCompanion extends UpdateCompanion<LocalSetting> {
  final Value<String> featureKey;
  final Value<String> name;
  final Value<bool> isEnabled;
  final Value<int> feePerOrder;
  final Value<int> rowid;
  const LocalSettingsCompanion({
    this.featureKey = const Value.absent(),
    this.name = const Value.absent(),
    this.isEnabled = const Value.absent(),
    this.feePerOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalSettingsCompanion.insert({
    required String featureKey,
    required String name,
    this.isEnabled = const Value.absent(),
    this.feePerOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : featureKey = Value(featureKey),
       name = Value(name);
  static Insertable<LocalSetting> custom({
    Expression<String>? featureKey,
    Expression<String>? name,
    Expression<bool>? isEnabled,
    Expression<int>? feePerOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (featureKey != null) 'feature_key': featureKey,
      if (name != null) 'name': name,
      if (isEnabled != null) 'is_enabled': isEnabled,
      if (feePerOrder != null) 'fee_per_order': feePerOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalSettingsCompanion copyWith({
    Value<String>? featureKey,
    Value<String>? name,
    Value<bool>? isEnabled,
    Value<int>? feePerOrder,
    Value<int>? rowid,
  }) {
    return LocalSettingsCompanion(
      featureKey: featureKey ?? this.featureKey,
      name: name ?? this.name,
      isEnabled: isEnabled ?? this.isEnabled,
      feePerOrder: feePerOrder ?? this.feePerOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (featureKey.present) {
      map['feature_key'] = Variable<String>(featureKey.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (isEnabled.present) {
      map['is_enabled'] = Variable<bool>(isEnabled.value);
    }
    if (feePerOrder.present) {
      map['fee_per_order'] = Variable<int>(feePerOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSettingsCompanion(')
          ..write('featureKey: $featureKey, ')
          ..write('name: $name, ')
          ..write('isEnabled: $isEnabled, ')
          ..write('feePerOrder: $feePerOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalMetaTable extends LocalMeta
    with TableInfo<$LocalMetaTable, LocalMetaData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalMetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalMetaData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  LocalMetaData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalMetaData(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $LocalMetaTable createAlias(String alias) {
    return $LocalMetaTable(attachedDatabase, alias);
  }
}

class LocalMetaData extends DataClass implements Insertable<LocalMetaData> {
  final String key;
  final String value;
  const LocalMetaData({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  LocalMetaCompanion toCompanion(bool nullToAbsent) {
    return LocalMetaCompanion(key: Value(key), value: Value(value));
  }

  factory LocalMetaData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalMetaData(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  LocalMetaData copyWith({String? key, String? value}) =>
      LocalMetaData(key: key ?? this.key, value: value ?? this.value);
  LocalMetaData copyWithCompanion(LocalMetaCompanion data) {
    return LocalMetaData(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalMetaData(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalMetaData &&
          other.key == this.key &&
          other.value == this.value);
}

class LocalMetaCompanion extends UpdateCompanion<LocalMetaData> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const LocalMetaCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalMetaCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<LocalMetaData> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalMetaCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return LocalMetaCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalMetaCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalPrintersTable extends LocalPrinters
    with TableInfo<$LocalPrintersTable, LocalPrinter> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalPrintersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _portMeta = const VerificationMeta('port');
  @override
  late final GeneratedColumn<int> port = GeneratedColumn<int>(
    'port',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(9100),
  );
  static const VerificationMeta _isDefaultMeta = const VerificationMeta(
    'isDefault',
  );
  @override
  late final GeneratedColumn<bool> isDefault = GeneratedColumn<bool>(
    'is_default',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_default" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    type,
    address,
    port,
    isDefault,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_printers';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalPrinter> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    } else if (isInserting) {
      context.missing(_addressMeta);
    }
    if (data.containsKey('port')) {
      context.handle(
        _portMeta,
        port.isAcceptableOrUnknown(data['port']!, _portMeta),
      );
    }
    if (data.containsKey('is_default')) {
      context.handle(
        _isDefaultMeta,
        isDefault.isAcceptableOrUnknown(data['is_default']!, _isDefaultMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalPrinter map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPrinter(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      )!,
      port: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}port'],
      )!,
      isDefault: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_default'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $LocalPrintersTable createAlias(String alias) {
    return $LocalPrintersTable(attachedDatabase, alias);
  }
}

class LocalPrinter extends DataClass implements Insertable<LocalPrinter> {
  final int id;
  final String name;
  final String type;
  final String address;
  final int port;
  final bool isDefault;
  final DateTime createdAt;
  const LocalPrinter({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.port,
    required this.isDefault,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['type'] = Variable<String>(type);
    map['address'] = Variable<String>(address);
    map['port'] = Variable<int>(port);
    map['is_default'] = Variable<bool>(isDefault);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  LocalPrintersCompanion toCompanion(bool nullToAbsent) {
    return LocalPrintersCompanion(
      id: Value(id),
      name: Value(name),
      type: Value(type),
      address: Value(address),
      port: Value(port),
      isDefault: Value(isDefault),
      createdAt: Value(createdAt),
    );
  }

  factory LocalPrinter.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPrinter(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      type: serializer.fromJson<String>(json['type']),
      address: serializer.fromJson<String>(json['address']),
      port: serializer.fromJson<int>(json['port']),
      isDefault: serializer.fromJson<bool>(json['isDefault']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'type': serializer.toJson<String>(type),
      'address': serializer.toJson<String>(address),
      'port': serializer.toJson<int>(port),
      'isDefault': serializer.toJson<bool>(isDefault),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  LocalPrinter copyWith({
    int? id,
    String? name,
    String? type,
    String? address,
    int? port,
    bool? isDefault,
    DateTime? createdAt,
  }) => LocalPrinter(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    address: address ?? this.address,
    port: port ?? this.port,
    isDefault: isDefault ?? this.isDefault,
    createdAt: createdAt ?? this.createdAt,
  );
  LocalPrinter copyWithCompanion(LocalPrintersCompanion data) {
    return LocalPrinter(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      type: data.type.present ? data.type.value : this.type,
      address: data.address.present ? data.address.value : this.address,
      port: data.port.present ? data.port.value : this.port,
      isDefault: data.isDefault.present ? data.isDefault.value : this.isDefault,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPrinter(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('address: $address, ')
          ..write('port: $port, ')
          ..write('isDefault: $isDefault, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, type, address, port, isDefault, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPrinter &&
          other.id == this.id &&
          other.name == this.name &&
          other.type == this.type &&
          other.address == this.address &&
          other.port == this.port &&
          other.isDefault == this.isDefault &&
          other.createdAt == this.createdAt);
}

class LocalPrintersCompanion extends UpdateCompanion<LocalPrinter> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> type;
  final Value<String> address;
  final Value<int> port;
  final Value<bool> isDefault;
  final Value<DateTime> createdAt;
  const LocalPrintersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.type = const Value.absent(),
    this.address = const Value.absent(),
    this.port = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  LocalPrintersCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String type,
    required String address,
    this.port = const Value.absent(),
    this.isDefault = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : name = Value(name),
       type = Value(type),
       address = Value(address);
  static Insertable<LocalPrinter> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? type,
    Expression<String>? address,
    Expression<int>? port,
    Expression<bool>? isDefault,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (type != null) 'type': type,
      if (address != null) 'address': address,
      if (port != null) 'port': port,
      if (isDefault != null) 'is_default': isDefault,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  LocalPrintersCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? type,
    Value<String>? address,
    Value<int>? port,
    Value<bool>? isDefault,
    Value<DateTime>? createdAt,
  }) {
    return LocalPrintersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      address: address ?? this.address,
      port: port ?? this.port,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (port.present) {
      map['port'] = Variable<int>(port.value);
    }
    if (isDefault.present) {
      map['is_default'] = Variable<bool>(isDefault.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPrintersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('type: $type, ')
          ..write('address: $address, ')
          ..write('port: $port, ')
          ..write('isDefault: $isDefault, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $LocalProductsTable localProducts = $LocalProductsTable(this);
  late final $LocalCategoriesTable localCategories = $LocalCategoriesTable(
    this,
  );
  late final $LocalOrdersTable localOrders = $LocalOrdersTable(this);
  late final $LocalOrderDetailsTable localOrderDetails =
      $LocalOrderDetailsTable(this);
  late final $LocalSettingsTable localSettings = $LocalSettingsTable(this);
  late final $LocalMetaTable localMeta = $LocalMetaTable(this);
  late final $LocalPrintersTable localPrinters = $LocalPrintersTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    localProducts,
    localCategories,
    localOrders,
    localOrderDetails,
    localSettings,
    localMeta,
    localPrinters,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'local_orders',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('local_order_details', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$LocalProductsTableCreateCompanionBuilder =
    LocalProductsCompanion Function({
      Value<int> id,
      Value<String?> sku,
      required String namaProduct,
      Value<int?> categoryId,
      Value<String?> categoryName,
      Value<String> satuan,
      Value<String?> foto,
      Value<double> harga,
      Value<String?> varian,
      Value<double> stok,
      Value<bool> isActive,
      Value<DateTime> updatedAt,
    });
typedef $$LocalProductsTableUpdateCompanionBuilder =
    LocalProductsCompanion Function({
      Value<int> id,
      Value<String?> sku,
      Value<String> namaProduct,
      Value<int?> categoryId,
      Value<String?> categoryName,
      Value<String> satuan,
      Value<String?> foto,
      Value<double> harga,
      Value<String?> varian,
      Value<double> stok,
      Value<bool> isActive,
      Value<DateTime> updatedAt,
    });

class $$LocalProductsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalProductsTable> {
  $$LocalProductsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sku => $composableBuilder(
    column: $table.sku,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get namaProduct => $composableBuilder(
    column: $table.namaProduct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryName => $composableBuilder(
    column: $table.categoryName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get satuan => $composableBuilder(
    column: $table.satuan,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get foto => $composableBuilder(
    column: $table.foto,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get harga => $composableBuilder(
    column: $table.harga,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get varian => $composableBuilder(
    column: $table.varian,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get stok => $composableBuilder(
    column: $table.stok,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalProductsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalProductsTable> {
  $$LocalProductsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sku => $composableBuilder(
    column: $table.sku,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get namaProduct => $composableBuilder(
    column: $table.namaProduct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryName => $composableBuilder(
    column: $table.categoryName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get satuan => $composableBuilder(
    column: $table.satuan,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get foto => $composableBuilder(
    column: $table.foto,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get harga => $composableBuilder(
    column: $table.harga,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get varian => $composableBuilder(
    column: $table.varian,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get stok => $composableBuilder(
    column: $table.stok,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalProductsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalProductsTable> {
  $$LocalProductsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sku =>
      $composableBuilder(column: $table.sku, builder: (column) => column);

  GeneratedColumn<String> get namaProduct => $composableBuilder(
    column: $table.namaProduct,
    builder: (column) => column,
  );

  GeneratedColumn<int> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get categoryName => $composableBuilder(
    column: $table.categoryName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get satuan =>
      $composableBuilder(column: $table.satuan, builder: (column) => column);

  GeneratedColumn<String> get foto =>
      $composableBuilder(column: $table.foto, builder: (column) => column);

  GeneratedColumn<double> get harga =>
      $composableBuilder(column: $table.harga, builder: (column) => column);

  GeneratedColumn<String> get varian =>
      $composableBuilder(column: $table.varian, builder: (column) => column);

  GeneratedColumn<double> get stok =>
      $composableBuilder(column: $table.stok, builder: (column) => column);

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$LocalProductsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalProductsTable,
          LocalProduct,
          $$LocalProductsTableFilterComposer,
          $$LocalProductsTableOrderingComposer,
          $$LocalProductsTableAnnotationComposer,
          $$LocalProductsTableCreateCompanionBuilder,
          $$LocalProductsTableUpdateCompanionBuilder,
          (
            LocalProduct,
            BaseReferences<_$AppDatabase, $LocalProductsTable, LocalProduct>,
          ),
          LocalProduct,
          PrefetchHooks Function()
        > {
  $$LocalProductsTableTableManager(_$AppDatabase db, $LocalProductsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalProductsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalProductsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalProductsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> sku = const Value.absent(),
                Value<String> namaProduct = const Value.absent(),
                Value<int?> categoryId = const Value.absent(),
                Value<String?> categoryName = const Value.absent(),
                Value<String> satuan = const Value.absent(),
                Value<String?> foto = const Value.absent(),
                Value<double> harga = const Value.absent(),
                Value<String?> varian = const Value.absent(),
                Value<double> stok = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => LocalProductsCompanion(
                id: id,
                sku: sku,
                namaProduct: namaProduct,
                categoryId: categoryId,
                categoryName: categoryName,
                satuan: satuan,
                foto: foto,
                harga: harga,
                varian: varian,
                stok: stok,
                isActive: isActive,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> sku = const Value.absent(),
                required String namaProduct,
                Value<int?> categoryId = const Value.absent(),
                Value<String?> categoryName = const Value.absent(),
                Value<String> satuan = const Value.absent(),
                Value<String?> foto = const Value.absent(),
                Value<double> harga = const Value.absent(),
                Value<String?> varian = const Value.absent(),
                Value<double> stok = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => LocalProductsCompanion.insert(
                id: id,
                sku: sku,
                namaProduct: namaProduct,
                categoryId: categoryId,
                categoryName: categoryName,
                satuan: satuan,
                foto: foto,
                harga: harga,
                varian: varian,
                stok: stok,
                isActive: isActive,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalProductsTable, LocalProduct>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalProductsTable,
                    LocalProduct
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalProductsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalProductsTable,
      LocalProduct,
      $$LocalProductsTableFilterComposer,
      $$LocalProductsTableOrderingComposer,
      $$LocalProductsTableAnnotationComposer,
      $$LocalProductsTableCreateCompanionBuilder,
      $$LocalProductsTableUpdateCompanionBuilder,
      (
        LocalProduct,
        BaseReferences<_$AppDatabase, $LocalProductsTable, LocalProduct>,
      ),
      LocalProduct,
      PrefetchHooks Function()
    >;
typedef $$LocalCategoriesTableCreateCompanionBuilder =
    LocalCategoriesCompanion Function({
      Value<int> id,
      required String name,
      Value<String> type,
    });
typedef $$LocalCategoriesTableUpdateCompanionBuilder =
    LocalCategoriesCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> type,
    });

class $$LocalCategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $LocalCategoriesTable> {
  $$LocalCategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalCategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalCategoriesTable> {
  $$LocalCategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalCategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalCategoriesTable> {
  $$LocalCategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);
}

class $$LocalCategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalCategoriesTable,
          LocalCategory,
          $$LocalCategoriesTableFilterComposer,
          $$LocalCategoriesTableOrderingComposer,
          $$LocalCategoriesTableAnnotationComposer,
          $$LocalCategoriesTableCreateCompanionBuilder,
          $$LocalCategoriesTableUpdateCompanionBuilder,
          (
            LocalCategory,
            BaseReferences<_$AppDatabase, $LocalCategoriesTable, LocalCategory>,
          ),
          LocalCategory,
          PrefetchHooks Function()
        > {
  $$LocalCategoriesTableTableManager(
    _$AppDatabase db,
    $LocalCategoriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalCategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> type = const Value.absent(),
          }) => LocalCategoriesCompanion(id: id, name: name, type: type),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
            Value<String> type = const Value.absent(),
          }) => LocalCategoriesCompanion.insert(id: id, name: name, type: type),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalCategoriesTable, LocalCategory>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalCategoriesTable,
                    LocalCategory
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalCategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalCategoriesTable,
      LocalCategory,
      $$LocalCategoriesTableFilterComposer,
      $$LocalCategoriesTableOrderingComposer,
      $$LocalCategoriesTableAnnotationComposer,
      $$LocalCategoriesTableCreateCompanionBuilder,
      $$LocalCategoriesTableUpdateCompanionBuilder,
      (
        LocalCategory,
        BaseReferences<_$AppDatabase, $LocalCategoriesTable, LocalCategory>,
      ),
      LocalCategory,
      PrefetchHooks Function()
    >;
typedef $$LocalOrdersTableCreateCompanionBuilder =
    LocalOrdersCompanion Function({
      Value<int> id,
      required String clientUuid,
      required String orderNo,
      required String outletCode,
      required String deviceCode,
      required DateTime tglOrder,
      Value<double> subTotal,
      Value<double> discount,
      Value<int> discountPct,
      Value<double> vat,
      Value<double> total,
      Value<String> pembayaranVia,
      Value<int> status,
      Value<int> jumlahItem,
      Value<int?> queueNumber,
      Value<String?> customerName,
      Value<int> syncStatus,
      Value<DateTime> createdAt,
    });
typedef $$LocalOrdersTableUpdateCompanionBuilder =
    LocalOrdersCompanion Function({
      Value<int> id,
      Value<String> clientUuid,
      Value<String> orderNo,
      Value<String> outletCode,
      Value<String> deviceCode,
      Value<DateTime> tglOrder,
      Value<double> subTotal,
      Value<double> discount,
      Value<int> discountPct,
      Value<double> vat,
      Value<double> total,
      Value<String> pembayaranVia,
      Value<int> status,
      Value<int> jumlahItem,
      Value<int?> queueNumber,
      Value<String?> customerName,
      Value<int> syncStatus,
      Value<DateTime> createdAt,
    });

final class $$LocalOrdersTableReferences
    extends BaseReferences<_$AppDatabase, $LocalOrdersTable, LocalOrder> {
  $$LocalOrdersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$LocalOrderDetailsTable, List<LocalOrderDetail>>
  _localOrderDetailsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.localOrderDetails,
        aliasName: 'local_orders__id__local_order_details__order_id',
      );

  $$LocalOrderDetailsTableProcessedTableManager get localOrderDetailsRefs {
    final manager = $$LocalOrderDetailsTableTableManager(
      $_db,
      $_db.localOrderDetails,
    ).filter((f) => f.orderId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _localOrderDetailsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$LocalOrdersTableFilterComposer
    extends Composer<_$AppDatabase, $LocalOrdersTable> {
  $$LocalOrdersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clientUuid => $composableBuilder(
    column: $table.clientUuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orderNo => $composableBuilder(
    column: $table.orderNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get outletCode => $composableBuilder(
    column: $table.outletCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceCode => $composableBuilder(
    column: $table.deviceCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get tglOrder => $composableBuilder(
    column: $table.tglOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get subTotal => $composableBuilder(
    column: $table.subTotal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get discount => $composableBuilder(
    column: $table.discount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get discountPct => $composableBuilder(
    column: $table.discountPct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get vat => $composableBuilder(
    column: $table.vat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pembayaranVia => $composableBuilder(
    column: $table.pembayaranVia,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get jumlahItem => $composableBuilder(
    column: $table.jumlahItem,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get queueNumber => $composableBuilder(
    column: $table.queueNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> localOrderDetailsRefs(
    Expression<bool> Function($$LocalOrderDetailsTableFilterComposer f) f,
  ) {
    final $$LocalOrderDetailsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localOrderDetails,
      getReferencedColumn: (t) => t.orderId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalOrderDetailsTableFilterComposer(
            $db: $db,
            $table: $db.localOrderDetails,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LocalOrdersTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalOrdersTable> {
  $$LocalOrdersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clientUuid => $composableBuilder(
    column: $table.clientUuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orderNo => $composableBuilder(
    column: $table.orderNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outletCode => $composableBuilder(
    column: $table.outletCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceCode => $composableBuilder(
    column: $table.deviceCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get tglOrder => $composableBuilder(
    column: $table.tglOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get subTotal => $composableBuilder(
    column: $table.subTotal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get discount => $composableBuilder(
    column: $table.discount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get discountPct => $composableBuilder(
    column: $table.discountPct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get vat => $composableBuilder(
    column: $table.vat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pembayaranVia => $composableBuilder(
    column: $table.pembayaranVia,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get jumlahItem => $composableBuilder(
    column: $table.jumlahItem,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get queueNumber => $composableBuilder(
    column: $table.queueNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalOrdersTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalOrdersTable> {
  $$LocalOrdersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get clientUuid => $composableBuilder(
    column: $table.clientUuid,
    builder: (column) => column,
  );

  GeneratedColumn<String> get orderNo =>
      $composableBuilder(column: $table.orderNo, builder: (column) => column);

  GeneratedColumn<String> get outletCode => $composableBuilder(
    column: $table.outletCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceCode => $composableBuilder(
    column: $table.deviceCode,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get tglOrder =>
      $composableBuilder(column: $table.tglOrder, builder: (column) => column);

  GeneratedColumn<double> get subTotal =>
      $composableBuilder(column: $table.subTotal, builder: (column) => column);

  GeneratedColumn<double> get discount =>
      $composableBuilder(column: $table.discount, builder: (column) => column);

  GeneratedColumn<int> get discountPct => $composableBuilder(
    column: $table.discountPct,
    builder: (column) => column,
  );

  GeneratedColumn<double> get vat =>
      $composableBuilder(column: $table.vat, builder: (column) => column);

  GeneratedColumn<double> get total =>
      $composableBuilder(column: $table.total, builder: (column) => column);

  GeneratedColumn<String> get pembayaranVia => $composableBuilder(
    column: $table.pembayaranVia,
    builder: (column) => column,
  );

  GeneratedColumn<int> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get jumlahItem => $composableBuilder(
    column: $table.jumlahItem,
    builder: (column) => column,
  );

  GeneratedColumn<int> get queueNumber => $composableBuilder(
    column: $table.queueNumber,
    builder: (column) => column,
  );

  GeneratedColumn<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get syncStatus => $composableBuilder(
    column: $table.syncStatus,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> localOrderDetailsRefs<T extends Object>(
    Expression<T> Function($$LocalOrderDetailsTableAnnotationComposer a) f,
  ) {
    final $$LocalOrderDetailsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.localOrderDetails,
          getReferencedColumn: (t) => t.orderId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$LocalOrderDetailsTableAnnotationComposer(
                $db: $db,
                $table: $db.localOrderDetails,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$LocalOrdersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalOrdersTable,
          LocalOrder,
          $$LocalOrdersTableFilterComposer,
          $$LocalOrdersTableOrderingComposer,
          $$LocalOrdersTableAnnotationComposer,
          $$LocalOrdersTableCreateCompanionBuilder,
          $$LocalOrdersTableUpdateCompanionBuilder,
          (LocalOrder, $$LocalOrdersTableReferences),
          LocalOrder,
          PrefetchHooks Function({bool localOrderDetailsRefs})
        > {
  $$LocalOrdersTableTableManager(_$AppDatabase db, $LocalOrdersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalOrdersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalOrdersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalOrdersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> clientUuid = const Value.absent(),
                Value<String> orderNo = const Value.absent(),
                Value<String> outletCode = const Value.absent(),
                Value<String> deviceCode = const Value.absent(),
                Value<DateTime> tglOrder = const Value.absent(),
                Value<double> subTotal = const Value.absent(),
                Value<double> discount = const Value.absent(),
                Value<int> discountPct = const Value.absent(),
                Value<double> vat = const Value.absent(),
                Value<double> total = const Value.absent(),
                Value<String> pembayaranVia = const Value.absent(),
                Value<int> status = const Value.absent(),
                Value<int> jumlahItem = const Value.absent(),
                Value<int?> queueNumber = const Value.absent(),
                Value<String?> customerName = const Value.absent(),
                Value<int> syncStatus = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => LocalOrdersCompanion(
                id: id,
                clientUuid: clientUuid,
                orderNo: orderNo,
                outletCode: outletCode,
                deviceCode: deviceCode,
                tglOrder: tglOrder,
                subTotal: subTotal,
                discount: discount,
                discountPct: discountPct,
                vat: vat,
                total: total,
                pembayaranVia: pembayaranVia,
                status: status,
                jumlahItem: jumlahItem,
                queueNumber: queueNumber,
                customerName: customerName,
                syncStatus: syncStatus,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String clientUuid,
                required String orderNo,
                required String outletCode,
                required String deviceCode,
                required DateTime tglOrder,
                Value<double> subTotal = const Value.absent(),
                Value<double> discount = const Value.absent(),
                Value<int> discountPct = const Value.absent(),
                Value<double> vat = const Value.absent(),
                Value<double> total = const Value.absent(),
                Value<String> pembayaranVia = const Value.absent(),
                Value<int> status = const Value.absent(),
                Value<int> jumlahItem = const Value.absent(),
                Value<int?> queueNumber = const Value.absent(),
                Value<String?> customerName = const Value.absent(),
                Value<int> syncStatus = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => LocalOrdersCompanion.insert(
                id: id,
                clientUuid: clientUuid,
                orderNo: orderNo,
                outletCode: outletCode,
                deviceCode: deviceCode,
                tglOrder: tglOrder,
                subTotal: subTotal,
                discount: discount,
                discountPct: discountPct,
                vat: vat,
                total: total,
                pembayaranVia: pembayaranVia,
                status: status,
                jumlahItem: jumlahItem,
                queueNumber: queueNumber,
                customerName: customerName,
                syncStatus: syncStatus,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalOrdersTable, LocalOrder>(table),
                  $$LocalOrdersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({localOrderDetailsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (localOrderDetailsRefs) db.localOrderDetails,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (localOrderDetailsRefs)
                    await $_getPrefetchedDataByColumns<
                      LocalOrder,
                      $LocalOrdersTable,
                      LocalOrderDetail,
                      $LocalOrderDetailsTable
                    >(
                      currentTable: table,
                      referencedTable: $$LocalOrdersTableReferences
                          ._localOrderDetailsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$LocalOrdersTableReferences(
                            db,
                            table,
                            p0,
                          ).localOrderDetailsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'order_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$LocalOrdersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalOrdersTable,
      LocalOrder,
      $$LocalOrdersTableFilterComposer,
      $$LocalOrdersTableOrderingComposer,
      $$LocalOrdersTableAnnotationComposer,
      $$LocalOrdersTableCreateCompanionBuilder,
      $$LocalOrdersTableUpdateCompanionBuilder,
      (LocalOrder, $$LocalOrdersTableReferences),
      LocalOrder,
      PrefetchHooks Function({bool localOrderDetailsRefs})
    >;
typedef $$LocalOrderDetailsTableCreateCompanionBuilder =
    LocalOrderDetailsCompanion Function({
      Value<int> id,
      required int orderId,
      Value<int> productId,
      required String namaProduct,
      Value<int> qty,
      Value<double> harga,
      Value<double> subTotal,
      Value<double> totalDetails,
    });
typedef $$LocalOrderDetailsTableUpdateCompanionBuilder =
    LocalOrderDetailsCompanion Function({
      Value<int> id,
      Value<int> orderId,
      Value<int> productId,
      Value<String> namaProduct,
      Value<int> qty,
      Value<double> harga,
      Value<double> subTotal,
      Value<double> totalDetails,
    });

final class $$LocalOrderDetailsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $LocalOrderDetailsTable,
          LocalOrderDetail
        > {
  $$LocalOrderDetailsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $LocalOrdersTable _orderIdTable(_$AppDatabase db) => db.localOrders
      .createAlias('local_order_details__order_id__local_orders__id');

  $$LocalOrdersTableProcessedTableManager get orderId {
    final $_column = $_itemColumn<int>('order_id')!;

    final manager = $$LocalOrdersTableTableManager(
      $_db,
      $_db.localOrders,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_orderIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LocalOrderDetailsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalOrderDetailsTable> {
  $$LocalOrderDetailsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get namaProduct => $composableBuilder(
    column: $table.namaProduct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get qty => $composableBuilder(
    column: $table.qty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get harga => $composableBuilder(
    column: $table.harga,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get subTotal => $composableBuilder(
    column: $table.subTotal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get totalDetails => $composableBuilder(
    column: $table.totalDetails,
    builder: (column) => ColumnFilters(column),
  );

  $$LocalOrdersTableFilterComposer get orderId {
    final $$LocalOrdersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orderId,
      referencedTable: $db.localOrders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalOrdersTableFilterComposer(
            $db: $db,
            $table: $db.localOrders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalOrderDetailsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalOrderDetailsTable> {
  $$LocalOrderDetailsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get namaProduct => $composableBuilder(
    column: $table.namaProduct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get qty => $composableBuilder(
    column: $table.qty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get harga => $composableBuilder(
    column: $table.harga,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get subTotal => $composableBuilder(
    column: $table.subTotal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get totalDetails => $composableBuilder(
    column: $table.totalDetails,
    builder: (column) => ColumnOrderings(column),
  );

  $$LocalOrdersTableOrderingComposer get orderId {
    final $$LocalOrdersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orderId,
      referencedTable: $db.localOrders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalOrdersTableOrderingComposer(
            $db: $db,
            $table: $db.localOrders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalOrderDetailsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalOrderDetailsTable> {
  $$LocalOrderDetailsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get namaProduct => $composableBuilder(
    column: $table.namaProduct,
    builder: (column) => column,
  );

  GeneratedColumn<int> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => column);

  GeneratedColumn<double> get harga =>
      $composableBuilder(column: $table.harga, builder: (column) => column);

  GeneratedColumn<double> get subTotal =>
      $composableBuilder(column: $table.subTotal, builder: (column) => column);

  GeneratedColumn<double> get totalDetails => $composableBuilder(
    column: $table.totalDetails,
    builder: (column) => column,
  );

  $$LocalOrdersTableAnnotationComposer get orderId {
    final $$LocalOrdersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orderId,
      referencedTable: $db.localOrders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocalOrdersTableAnnotationComposer(
            $db: $db,
            $table: $db.localOrders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LocalOrderDetailsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalOrderDetailsTable,
          LocalOrderDetail,
          $$LocalOrderDetailsTableFilterComposer,
          $$LocalOrderDetailsTableOrderingComposer,
          $$LocalOrderDetailsTableAnnotationComposer,
          $$LocalOrderDetailsTableCreateCompanionBuilder,
          $$LocalOrderDetailsTableUpdateCompanionBuilder,
          (LocalOrderDetail, $$LocalOrderDetailsTableReferences),
          LocalOrderDetail,
          PrefetchHooks Function({bool orderId})
        > {
  $$LocalOrderDetailsTableTableManager(
    _$AppDatabase db,
    $LocalOrderDetailsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalOrderDetailsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalOrderDetailsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalOrderDetailsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> orderId = const Value.absent(),
                Value<int> productId = const Value.absent(),
                Value<String> namaProduct = const Value.absent(),
                Value<int> qty = const Value.absent(),
                Value<double> harga = const Value.absent(),
                Value<double> subTotal = const Value.absent(),
                Value<double> totalDetails = const Value.absent(),
              }) => LocalOrderDetailsCompanion(
                id: id,
                orderId: orderId,
                productId: productId,
                namaProduct: namaProduct,
                qty: qty,
                harga: harga,
                subTotal: subTotal,
                totalDetails: totalDetails,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int orderId,
                Value<int> productId = const Value.absent(),
                required String namaProduct,
                Value<int> qty = const Value.absent(),
                Value<double> harga = const Value.absent(),
                Value<double> subTotal = const Value.absent(),
                Value<double> totalDetails = const Value.absent(),
              }) => LocalOrderDetailsCompanion.insert(
                id: id,
                orderId: orderId,
                productId: productId,
                namaProduct: namaProduct,
                qty: qty,
                harga: harga,
                subTotal: subTotal,
                totalDetails: totalDetails,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalOrderDetailsTable, LocalOrderDetail>(table),
                  $$LocalOrderDetailsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({orderId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (orderId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.orderId,
                        referencedTable: $$LocalOrderDetailsTableReferences
                            ._orderIdTable(db),
                        referencedColumn: $$LocalOrderDetailsTableReferences
                            ._orderIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LocalOrderDetailsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalOrderDetailsTable,
      LocalOrderDetail,
      $$LocalOrderDetailsTableFilterComposer,
      $$LocalOrderDetailsTableOrderingComposer,
      $$LocalOrderDetailsTableAnnotationComposer,
      $$LocalOrderDetailsTableCreateCompanionBuilder,
      $$LocalOrderDetailsTableUpdateCompanionBuilder,
      (LocalOrderDetail, $$LocalOrderDetailsTableReferences),
      LocalOrderDetail,
      PrefetchHooks Function({bool orderId})
    >;
typedef $$LocalSettingsTableCreateCompanionBuilder =
    LocalSettingsCompanion Function({
      required String featureKey,
      required String name,
      Value<bool> isEnabled,
      Value<int> feePerOrder,
      Value<int> rowid,
    });
typedef $$LocalSettingsTableUpdateCompanionBuilder =
    LocalSettingsCompanion Function({
      Value<String> featureKey,
      Value<String> name,
      Value<bool> isEnabled,
      Value<int> feePerOrder,
      Value<int> rowid,
    });

class $$LocalSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalSettingsTable> {
  $$LocalSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get featureKey => $composableBuilder(
    column: $table.featureKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isEnabled => $composableBuilder(
    column: $table.isEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get feePerOrder => $composableBuilder(
    column: $table.feePerOrder,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalSettingsTable> {
  $$LocalSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get featureKey => $composableBuilder(
    column: $table.featureKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isEnabled => $composableBuilder(
    column: $table.isEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get feePerOrder => $composableBuilder(
    column: $table.feePerOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalSettingsTable> {
  $$LocalSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get featureKey => $composableBuilder(
    column: $table.featureKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<bool> get isEnabled =>
      $composableBuilder(column: $table.isEnabled, builder: (column) => column);

  GeneratedColumn<int> get feePerOrder => $composableBuilder(
    column: $table.feePerOrder,
    builder: (column) => column,
  );
}

class $$LocalSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalSettingsTable,
          LocalSetting,
          $$LocalSettingsTableFilterComposer,
          $$LocalSettingsTableOrderingComposer,
          $$LocalSettingsTableAnnotationComposer,
          $$LocalSettingsTableCreateCompanionBuilder,
          $$LocalSettingsTableUpdateCompanionBuilder,
          (
            LocalSetting,
            BaseReferences<_$AppDatabase, $LocalSettingsTable, LocalSetting>,
          ),
          LocalSetting,
          PrefetchHooks Function()
        > {
  $$LocalSettingsTableTableManager(_$AppDatabase db, $LocalSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> featureKey = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<bool> isEnabled = const Value.absent(),
                Value<int> feePerOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalSettingsCompanion(
                featureKey: featureKey,
                name: name,
                isEnabled: isEnabled,
                feePerOrder: feePerOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String featureKey,
                required String name,
                Value<bool> isEnabled = const Value.absent(),
                Value<int> feePerOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalSettingsCompanion.insert(
                featureKey: featureKey,
                name: name,
                isEnabled: isEnabled,
                feePerOrder: feePerOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalSettingsTable, LocalSetting>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalSettingsTable,
                    LocalSetting
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalSettingsTable,
      LocalSetting,
      $$LocalSettingsTableFilterComposer,
      $$LocalSettingsTableOrderingComposer,
      $$LocalSettingsTableAnnotationComposer,
      $$LocalSettingsTableCreateCompanionBuilder,
      $$LocalSettingsTableUpdateCompanionBuilder,
      (
        LocalSetting,
        BaseReferences<_$AppDatabase, $LocalSettingsTable, LocalSetting>,
      ),
      LocalSetting,
      PrefetchHooks Function()
    >;
typedef $$LocalMetaTableCreateCompanionBuilder = LocalMetaCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$LocalMetaTableUpdateCompanionBuilder = LocalMetaCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$LocalMetaTableFilterComposer
    extends Composer<_$AppDatabase, $LocalMetaTable> {
  $$LocalMetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalMetaTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalMetaTable> {
  $$LocalMetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalMetaTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalMetaTable> {
  $$LocalMetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$LocalMetaTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalMetaTable,
          LocalMetaData,
          $$LocalMetaTableFilterComposer,
          $$LocalMetaTableOrderingComposer,
          $$LocalMetaTableAnnotationComposer,
          $$LocalMetaTableCreateCompanionBuilder,
          $$LocalMetaTableUpdateCompanionBuilder,
          (
            LocalMetaData,
            BaseReferences<_$AppDatabase, $LocalMetaTable, LocalMetaData>,
          ),
          LocalMetaData,
          PrefetchHooks Function()
        > {
  $$LocalMetaTableTableManager(_$AppDatabase db, $LocalMetaTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalMetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalMetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalMetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => LocalMetaCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => LocalMetaCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalMetaTable, LocalMetaData>(table),
                  BaseReferences<_$AppDatabase, $LocalMetaTable, LocalMetaData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalMetaTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalMetaTable,
      LocalMetaData,
      $$LocalMetaTableFilterComposer,
      $$LocalMetaTableOrderingComposer,
      $$LocalMetaTableAnnotationComposer,
      $$LocalMetaTableCreateCompanionBuilder,
      $$LocalMetaTableUpdateCompanionBuilder,
      (
        LocalMetaData,
        BaseReferences<_$AppDatabase, $LocalMetaTable, LocalMetaData>,
      ),
      LocalMetaData,
      PrefetchHooks Function()
    >;
typedef $$LocalPrintersTableCreateCompanionBuilder =
    LocalPrintersCompanion Function({
      Value<int> id,
      required String name,
      required String type,
      required String address,
      Value<int> port,
      Value<bool> isDefault,
      Value<DateTime> createdAt,
    });
typedef $$LocalPrintersTableUpdateCompanionBuilder =
    LocalPrintersCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> type,
      Value<String> address,
      Value<int> port,
      Value<bool> isDefault,
      Value<DateTime> createdAt,
    });

class $$LocalPrintersTableFilterComposer
    extends Composer<_$AppDatabase, $LocalPrintersTable> {
  $$LocalPrintersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get port => $composableBuilder(
    column: $table.port,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LocalPrintersTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalPrintersTable> {
  $$LocalPrintersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get port => $composableBuilder(
    column: $table.port,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDefault => $composableBuilder(
    column: $table.isDefault,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocalPrintersTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalPrintersTable> {
  $$LocalPrintersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<int> get port =>
      $composableBuilder(column: $table.port, builder: (column) => column);

  GeneratedColumn<bool> get isDefault =>
      $composableBuilder(column: $table.isDefault, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$LocalPrintersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalPrintersTable,
          LocalPrinter,
          $$LocalPrintersTableFilterComposer,
          $$LocalPrintersTableOrderingComposer,
          $$LocalPrintersTableAnnotationComposer,
          $$LocalPrintersTableCreateCompanionBuilder,
          $$LocalPrintersTableUpdateCompanionBuilder,
          (
            LocalPrinter,
            BaseReferences<_$AppDatabase, $LocalPrintersTable, LocalPrinter>,
          ),
          LocalPrinter,
          PrefetchHooks Function()
        > {
  $$LocalPrintersTableTableManager(_$AppDatabase db, $LocalPrintersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalPrintersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalPrintersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalPrintersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<int> port = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => LocalPrintersCompanion(
                id: id,
                name: name,
                type: type,
                address: address,
                port: port,
                isDefault: isDefault,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String type,
                required String address,
                Value<int> port = const Value.absent(),
                Value<bool> isDefault = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => LocalPrintersCompanion.insert(
                id: id,
                name: name,
                type: type,
                address: address,
                port: port,
                isDefault: isDefault,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LocalPrintersTable, LocalPrinter>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalPrintersTable,
                    LocalPrinter
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalPrintersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalPrintersTable,
      LocalPrinter,
      $$LocalPrintersTableFilterComposer,
      $$LocalPrintersTableOrderingComposer,
      $$LocalPrintersTableAnnotationComposer,
      $$LocalPrintersTableCreateCompanionBuilder,
      $$LocalPrintersTableUpdateCompanionBuilder,
      (
        LocalPrinter,
        BaseReferences<_$AppDatabase, $LocalPrintersTable, LocalPrinter>,
      ),
      LocalPrinter,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$LocalProductsTableTableManager get localProducts =>
      $$LocalProductsTableTableManager(_db, _db.localProducts);
  $$LocalCategoriesTableTableManager get localCategories =>
      $$LocalCategoriesTableTableManager(_db, _db.localCategories);
  $$LocalOrdersTableTableManager get localOrders =>
      $$LocalOrdersTableTableManager(_db, _db.localOrders);
  $$LocalOrderDetailsTableTableManager get localOrderDetails =>
      $$LocalOrderDetailsTableTableManager(_db, _db.localOrderDetails);
  $$LocalSettingsTableTableManager get localSettings =>
      $$LocalSettingsTableTableManager(_db, _db.localSettings);
  $$LocalMetaTableTableManager get localMeta =>
      $$LocalMetaTableTableManager(_db, _db.localMeta);
  $$LocalPrintersTableTableManager get localPrinters =>
      $$LocalPrintersTableTableManager(_db, _db.localPrinters);
}
