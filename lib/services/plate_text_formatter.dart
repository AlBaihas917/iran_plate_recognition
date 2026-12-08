import '../services/plate_character.dart';
import 'plate_class_mapper.dart';

class PlateTextFormatter {
  final PlateClassMapper _mapper;

  PlateTextFormatter({PlateClassMapper? mapper})
      : _mapper = mapper ?? PlateClassMapper();

  String format(List<PlateCharacterDetection> characters) {
    final sorted = [...characters]
      ..sort((a, b) => a.x.compareTo(b.x));

    final letterIndex = sorted.indexWhere(
      (c) => c.classIndex >= 11 && c.classIndex <= 34,
    );

    if (letterIndex < 0) {
      return sorted.map((c) => _mapper.map(c.classIndex) ?? '').join();
    }

    final leftDigits = sorted
        .take(letterIndex)
        .map((c) => _mapper.map(c.classIndex) ?? '')
        .join();
    final letter = _mapper.map(sorted[letterIndex].classIndex) ?? '';
    final rightDigits = sorted
        .skip(letterIndex + 1)
        .map((c) => _mapper.map(c.classIndex) ?? '')
        .join();

    if (leftDigits.length != 2 || rightDigits.length != 5) {
      return sorted.map((c) => _mapper.map(c.classIndex) ?? '').join();
    }

    return '${rightDigits.substring(3, 5)} '
        '${rightDigits.substring(0, 3)} $letter $leftDigits';
  }
}
