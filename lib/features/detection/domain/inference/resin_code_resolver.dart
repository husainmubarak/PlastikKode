class ResinCodeResolution {
  const ResinCodeResolution({
    required this.rawText,
    required this.normalizedText,
    required this.candidateCodes,
  });
  final String rawText;
  final String normalizedText;
  final Set<int> candidateCodes;
  int? get uniqueCode =>
      candidateCodes.length == 1 ? candidateCodes.single : null;
  bool get isAmbiguous => candidateCodes.length > 1;
}

abstract interface class ResinCodeResolver {
  ResinCodeResolution resolve(String rawText);
}

class DefaultResinCodeResolver implements ResinCodeResolver {
  const DefaultResinCodeResolver();

  @override
  ResinCodeResolution resolve(String rawText) {
    final uppercase = rawText.toUpperCase();
    final tokens = RegExp(r'[A-Z]+|[0-9]+')
        .allMatches(uppercase)
        .map((match) => match.group(0)!)
        .toList();
    final candidates = <int>{};
    for (final token in tokens) {
      final code = switch (token) {
        '1' || 'PET' || 'PETE' => 1,
        '2' || 'HDPE' => 2,
        '3' || 'PVC' => 3,
        '4' || 'LDPE' => 4,
        '5' || 'PP' => 5,
        '6' || 'PS' => 6,
        '7' || 'OTHER' => 7,
        _ => null,
      };
      if (code != null) candidates.add(code);
    }
    return ResinCodeResolution(
      rawText: rawText,
      normalizedText: tokens.join(' '),
      candidateCodes: Set.unmodifiable(candidates),
    );
  }
}
