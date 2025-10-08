class FilterModel {
  final List<String> tags;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final String? type;

  const FilterModel({
    this.tags = const [],
    this.dateFrom,
    this.dateTo,
    this.type,
  });

  FilterModel copyWith({
    List<String>? tags,
    DateTime? dateFrom,
    DateTime? dateTo,
    String? type,
  }) {
    return FilterModel(
      tags: tags ?? this.tags,
      dateFrom: dateFrom ?? this.dateFrom,
      dateTo: dateTo ?? this.dateTo,
      type: type ?? this.type,
    );
  }
}
